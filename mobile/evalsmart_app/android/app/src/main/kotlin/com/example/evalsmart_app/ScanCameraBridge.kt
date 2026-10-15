package com.example.evalsmart_app

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.hardware.camera2.*
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Range
import android.util.Size
import android.util.Log
import android.view.Surface
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.ByteArrayOutputStream

/** Layout of the texture after Android's SurfaceTexture sensor transform. */
internal fun scanTextureLayout(
    bufferWidth: Int,
    bufferHeight: Int,
    sensorDegrees: Int,
    displayDegrees: Int,
): Map<String, Int> {
    // SurfaceTexture already compensates for sensor orientation. Flutter must
    // size that upright image, not stretch it into the raw landscape buffer.
    val swapSides = sensorDegrees % 180 != 0
    return mapOf(
        "width" to if (swapSides) bufferHeight else bufferWidth,
        "height" to if (swapSides) bufferWidth else bufferHeight,
        // Only display rotation remains; do not apply sensor rotation twice.
        "rotation" to (360 - displayDegrees) % 360,
    )
}

/** Camera2 runs on a worker thread; Flutter receives only throttled JPEG previews. */
class ScanCameraBridge(private val activity: Activity, engine: FlutterEngine) {
    companion object {
        const val PERMISSION_REQUEST = 9041
        private const val TAG = "EvalSmartScanCamera"
    }
    private val main = Handler(Looper.getMainLooper())
    private val thread = HandlerThread("EvalSmartScanCamera").apply { start() }
    private val worker = Handler(thread.looper)
    // Image conversion/JPEG compression must never delay camera commands such
    // as torch updates. A slow frame used to block the same Handler queue.
    private val analysisThread = HandlerThread("EvalSmartScanAnalysis").apply { start() }
    private val analysisWorker = Handler(analysisThread.looper)
    private val manager = activity.getSystemService(Activity.CAMERA_SERVICE) as CameraManager
    private val textures: TextureRegistry = engine.renderer
    private var texture: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null
    private var camera: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var previewRequest: CaptureRequest.Builder? = null
    private var torchReply: MethodChannel.Result? = null
    private var supportsTorch = false
    @Volatile private var torchEnabled = false
    private var analysis: ImageReader? = null
    private var photos: ImageReader? = null
    private var opening: MethodChannel.Result? = null
    private var taking: MethodChannel.Result? = null
    private var permissionCall: MethodCall? = null
    private var permissionReply: MethodChannel.Result? = null
    @Volatile private var generation = 0
    private var orientation = 90
    @Volatile private var previewBytes: ByteArray? = null
    @Volatile private var previewSequence = 0L
    @Volatile private var lastPreviewTime = 0L
    @Volatile private var lightingRevision = 0
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "evalsmart/scan_camera")

    init { channel.setMethodCallHandler { call, result ->
        when (call.method) {
            "open" -> {
                if (activity.checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                    permissionCall = call
                    permissionReply = result
                    activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), PERMISSION_REQUEST)
                } else open(call, result)
            }
            "preview" -> result.success(previewBytes?.let {
                mapOf("bytes" to it, "sequence" to previewSequence)
            })
            "capture" -> capture(call.argument<Int>("rotation") ?: 0, result)
            "torch" -> setTorch(call.argument<Boolean>("enabled") == true, result)
            "close" -> { close(); result.success(null) }
            else -> result.notImplemented()
        }
    } }

    fun permissionResult(grants: IntArray) {
        val call = permissionCall
        val reply = permissionReply
        permissionCall = null
        permissionReply = null
        if (reply == null || call == null) return
        if (grants.isNotEmpty() && grants[0] == PackageManager.PERMISSION_GRANTED) open(call, reply)
        else reply.error("CAMERA_PERMISSION", "Allow camera access in app settings, then reconnect.", null)
    }

    private fun failOpen(message: String, ticket: Int = generation) {
        main.post {
            if (ticket != generation) return@post
            opening?.error("CAMERA_OPEN", message, null)
            opening = null
            close()
        }
    }

    private fun previewSize(sizes: Array<Size>, photoSize: Size): Size {
        val bounded = sizes.filter { it.width <= 1920 && it.height <= 1080 }
        // Prefer the photo's aspect ratio (usually 4:3) over a narrow 16:9
        // video crop. This gives the portrait scanner more usable width.
        val matching = bounded.filter {
            kotlin.math.abs(it.width.toDouble() / it.height -
                photoSize.width.toDouble() / photoSize.height) < 0.02
        }
        return (if (matching.isNotEmpty()) matching else bounded)
            .minByOrNull { kotlin.math.abs(it.width * it.height - 1280 * 960) }
            ?: sizes.minByOrNull { it.width * it.height }!!
    }

    @Suppress("MissingPermission", "DEPRECATION")
    private fun open(call: MethodCall, result: MethodChannel.Result) {
        close()
        val ticket = generation
        opening = result
        try {
            val ids = manager.cameraIdList
            if (ids.isEmpty()) { failOpen("No camera was found."); return }
            val requested = call.argument<String>("deviceId")
            val facing = if (call.argument<Boolean>("front") == true)
                CameraCharacteristics.LENS_FACING_FRONT else CameraCharacteristics.LENS_FACING_BACK
            val id = ids.firstOrNull { it == requested } ?: ids.firstOrNull {
                manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == facing
            } ?: ids.first()
            val info = manager.getCameraCharacteristics(id)
            supportsTorch = info.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
            val map = info.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
                ?: throw IllegalStateException("Camera has no supported image sizes.")
            val common = map.getOutputSizes(ImageFormat.YUV_420_888).filter { yuv ->
                map.getOutputSizes(android.graphics.SurfaceTexture::class.java).any { it == yuv }
            }.toTypedArray()
            val jpegSizes = map.getOutputSizes(ImageFormat.JPEG)
            val photoSize = jpegSizes.filter { it.width * it.height <= 5_000_000 }
                .maxByOrNull { it.width * it.height } ?: jpegSizes.minByOrNull { it.width * it.height }!!
            val size = previewSize(if (common.isNotEmpty()) common
                else map.getOutputSizes(ImageFormat.YUV_420_888), photoSize)
            val displayDegrees = when (activity.windowManager.defaultDisplay.rotation) {
                Surface.ROTATION_90 -> 90
                Surface.ROTATION_180 -> 180
                Surface.ROTATION_270 -> 270
                else -> 0
            }
            val sensor = info.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
            orientation = (sensor - displayDegrees + 360) % 360
            val previewLayout = scanTextureLayout(size.width, size.height, sensor, displayDegrees)
            texture = textures.createSurfaceTexture()
            texture!!.surfaceTexture().setDefaultBufferSize(size.width, size.height)
            surface = Surface(texture!!.surfaceTexture())
            analysis = ImageReader.newInstance(size.width, size.height, ImageFormat.YUV_420_888, 2)
            photos = ImageReader.newInstance(photoSize.width, photoSize.height, ImageFormat.JPEG, 2)
            analysis!!.setOnImageAvailableListener({ reader ->
                val image = try { reader.acquireLatestImage() } catch (_: Exception) { null }
                if (image != null) {
                    try {
                        val now = android.os.SystemClock.elapsedRealtime()
                        if (ticket == generation && now - lastPreviewTime >= 950) {
                            lastPreviewTime = now
                            val frameLighting = lightingRevision
                            val plane = image.planes[0]
                            val buffer = plane.buffer
                            val pixels = IntArray(image.width * image.height)
                            for (y in 0 until image.height) {
                                for (x in 0 until image.width) {
                                    val luminance = buffer.get(y * plane.rowStride + x * plane.pixelStride).toInt() and 255
                                    pixels[y * image.width + x] = -0x1000000 or
                                        (luminance shl 16) or (luminance shl 8) or luminance
                                }
                            }
                            val bitmap = Bitmap.createBitmap(pixels, image.width, image.height, Bitmap.Config.ARGB_8888)
                            val rotated = if (orientation == 0) bitmap else Bitmap.createBitmap(bitmap,
                                0, 0, bitmap.width, bitmap.height, Matrix().apply {
                                    postRotate(orientation.toFloat())
                                }, false)
                            val output = ByteArrayOutputStream()
                            rotated.compress(Bitmap.CompressFormat.JPEG, 90, output)
                            if (ticket == generation && frameLighting == lightingRevision) {
                                previewBytes = output.toByteArray()
                                previewSequence++
                            }
                            if (rotated !== bitmap) rotated.recycle()
                            bitmap.recycle()
                        }
                    } catch (_: Exception) {
                        // Keep the preview live; one bad analysis frame is not fatal.
                    } finally { image.close() }
                }
            }, analysisWorker)
            photos!!.setOnImageAvailableListener({ reader ->
                val image = try { reader.acquireLatestImage() } catch (_: Exception) { null }
                if (image != null) {
                    try {
                        val buffer = image.planes[0].buffer
                        val bytes = ByteArray(buffer.remaining())
                        buffer.get(bytes)
                        main.post {
                            if (ticket == generation) {
                                taking?.success(bytes)
                                taking = null
                            }
                        }
                    } finally { image.close() }
                }
            }, worker)
            val options = ids.map { cameraId ->
                val lens = manager.getCameraCharacteristics(cameraId).get(CameraCharacteristics.LENS_FACING)
                mapOf("id" to cameraId, "label" to when (lens) {
                    CameraCharacteristics.LENS_FACING_BACK -> "Rear camera ($cameraId)"
                    CameraCharacteristics.LENS_FACING_FRONT -> "Front camera ($cameraId)"
                    else -> "External camera ($cameraId)"
                })
            }
            manager.openCamera(id, object : CameraDevice.StateCallback() {
                override fun onOpened(device: CameraDevice) {
                    if (ticket != generation) { device.close(); return }
                    camera = device
                    val outputs = listOf(surface!!, analysis!!.surface, photos!!.surface)
                    device.createCaptureSession(outputs, object : CameraCaptureSession.StateCallback() {
                        override fun onConfigured(active: CameraCaptureSession) {
                            if (ticket != generation) { active.close(); return }
                            session = active
                            try {
                                val request = device.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
                                    addTarget(surface!!)
                                    addTarget(analysis!!.surface)
                                    set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
                                    set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON)
                                    if (supportsTorch) set(CaptureRequest.FLASH_MODE, CaptureRequest.FLASH_MODE_OFF)
                                    val ranges = info.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES)
                                    val fps = ranges?.filter { it.upper <= 30 }
                                        ?.minByOrNull { kotlin.math.abs(it.upper - 15) }
                                    if (fps != null) set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, fps)
                                }
                                active.setRepeatingRequest(request.build(), null, worker)
                                previewRequest = request
                                main.post {
                                    if (ticket == generation) {
                                        opening?.success(previewLayout + mapOf(
                                            "textureId" to texture!!.id(),
                                            "supportsTorch" to supportsTorch,
                                            "deviceId" to id, "cameras" to options))
                                        opening = null
                                    }
                                }
                            } catch (e: Exception) { failOpen(e.message ?: "Camera preview failed.", ticket) }
                        }
                        override fun onConfigureFailed(active: CameraCaptureSession) {
                            if (ticket == generation) failOpen("Camera configuration failed. Choose another camera and reconnect.", ticket)
                        }
                    }, worker)
                }
                override fun onDisconnected(device: CameraDevice) {
                    device.close()
                    if (ticket == generation) failOpen("Camera disconnected. Reconnect.", ticket)
                }
                override fun onError(device: CameraDevice, error: Int) {
                    device.close()
                    if (ticket == generation) failOpen("Camera is busy or unavailable ($error). Reconnect.", ticket)
                }
            }, worker)
            main.postDelayed({
                if (ticket == generation && opening != null) failOpen("Camera opening timed out. Reconnect.", ticket)
            }, 10000)
        } catch (e: Exception) { failOpen(e.message ?: "Unable to open camera.") }
    }

    private fun setTorch(enabled: Boolean, result: MethodChannel.Result) {
        val active = session
        val request = previewRequest
        if (!supportsTorch || active == null || request == null) {
            result.error("CAMERA_TORCH", "This camera has no available flashlight.", null)
            return
        }
        if (torchReply != null || taking != null) {
            result.error("CAMERA_BUSY", "Wait for the current camera operation.", null)
            return
        }
        torchReply = result
        val ticket = generation
        val previous = torchEnabled
        val requestedAt = android.os.SystemClock.elapsedRealtime()
        Log.i(TAG, "Torch requested: enabled=$enabled")
        worker.post {
            if (ticket != generation) return@post
            Log.i(TAG, "Torch dispatch after ${android.os.SystemClock.elapsedRealtime() - requestedAt}ms")
            try {
                request.set(CaptureRequest.FLASH_MODE,
                    if (enabled) CaptureRequest.FLASH_MODE_TORCH else CaptureRequest.FLASH_MODE_OFF)
                active.setRepeatingRequest(request.build(), null, worker)
                lightingRevision++
                previewBytes = null // Discard the cached image from the old lighting.
                lastPreviewTime = 0
                main.post {
                    if (ticket == generation && torchReply === result) {
                        torchEnabled = enabled
                        torchReply = null
                        Log.i(TAG, "Torch request accepted: enabled=$enabled in ${android.os.SystemClock.elapsedRealtime() - requestedAt}ms")
                        result.success(enabled)
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Torch request rejected; restoring preview", e)
                var restored = false
                try {
                    request.set(CaptureRequest.FLASH_MODE,
                        if (previous) CaptureRequest.FLASH_MODE_TORCH else CaptureRequest.FLASH_MODE_OFF)
                    active.setRepeatingRequest(request.build(), null, worker)
                    restored = true
                } catch (restoreError: Exception) {
                    Log.e(TAG, "Preview restore failed; Flutter must reconnect with torch off", restoreError)
                }
                main.post {
                    if (ticket == generation && torchReply === result) {
                        torchReply = null
                        result.error(if (restored) "CAMERA_TORCH" else "CAMERA_TORCH_CLOSED",
                            e.message ?: "Flashlight could not be changed.", null)
                        if (!restored) close()
                    }
                }
            }
        }
    }

    private fun capture(extraRotation: Int, result: MethodChannel.Result) {
        val device = camera
        val active = session
        if (device == null || active == null || taking != null || torchReply != null) {
            result.error("CAMERA_CAPTURE", "Camera is not ready.", null); return
        }
        taking = result
        val ticket = generation
        worker.post {
            if (ticket != generation) return@post
            try {
                val request = device.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply {
                    addTarget(photos!!.surface)
                    set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
                    set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON)
                    if (supportsTorch) set(CaptureRequest.FLASH_MODE,
                        if (torchEnabled) CaptureRequest.FLASH_MODE_TORCH else CaptureRequest.FLASH_MODE_OFF)
                    set(CaptureRequest.JPEG_ORIENTATION, (orientation + extraRotation) % 360)
                    set(CaptureRequest.JPEG_QUALITY, 97.toByte())
                }
                active.capture(request.build(), object : CameraCaptureSession.CaptureCallback() {
                    override fun onCaptureFailed(session: CameraCaptureSession, request: CaptureRequest, failure: CaptureFailure) {
                        main.post {
                            if (ticket != generation || taking !== result) return@post
                            taking?.error("CAMERA_CAPTURE", "Photo capture failed. Try again.", null)
                            taking = null
                            close()
                        }
                    }
                }, worker)
            } catch (e: Exception) {
                main.post {
                    if (ticket == generation && taking === result) {
                        taking?.error("CAMERA_CAPTURE", e.message, null)
                        taking = null
                        close()
                    }
                }
            }
        }
        main.postDelayed({
            if (ticket == generation && taking === result) {
                taking?.error("CAMERA_CAPTURE", "Photo capture timed out. Reconnect.", null)
                taking = null
                close() // A late JPEG must never be returned for the next paper.
            }
        }, 8000)
    }

    fun close() {
        generation++
        lightingRevision++
        opening?.error("CAMERA_CLOSED", "Camera was closed.", null)
        opening = null
        taking?.error("CAMERA_CLOSED", "Camera was closed.", null)
        taking = null
        torchReply?.error("CAMERA_CLOSED", "Camera was closed.", null)
        torchReply = null
        torchEnabled = false
        supportsTorch = false
        previewRequest = null
        permissionReply?.error("CAMERA_CLOSED", "Camera was closed.", null)
        permissionReply = null
        permissionCall = null
        session?.close(); session = null
        camera?.close(); camera = null
        // Do not invalidate Image buffers while the analysis thread is reading
        // them. Camera closure stops new frames; old callbacks skip generation.
        val oldAnalysis = analysis
        analysis = null
        if (oldAnalysis != null) analysisWorker.post { oldAnalysis.close() }
        photos?.close(); photos = null
        surface?.release(); surface = null
        texture?.release(); texture = null
        previewBytes = null
        previewSequence = 0
        lastPreviewTime = 0
    }

    fun dispose() {
        close()
        channel.setMethodCallHandler(null)
        thread.quitSafely()
        analysisThread.quitSafely()
    }
}
