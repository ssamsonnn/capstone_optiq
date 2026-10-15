package com.example.evalsmart_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var scanCamera: ScanCameraBridge? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        scanCamera = ScanCameraBridge(this, flutterEngine)
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == ScanCameraBridge.PERMISSION_REQUEST) scanCamera?.permissionResult(grantResults)
    }
    override fun onDestroy() {
        scanCamera?.dispose()
        super.onDestroy()
    }
}
