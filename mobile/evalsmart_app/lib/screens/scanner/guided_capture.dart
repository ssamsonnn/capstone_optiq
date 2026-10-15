import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:evalsmart_app/services/camera_scan_service.dart';
import 'package:evalsmart_app/services/capture_stability_gate.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'scan_camera.dart';
import 'scan_camera_factory.dart';

Future<Uint8List?> captureGuidedPaper(
  BuildContext context, {
  required String token,
  required String mode,
  bool front = false,
  int pageNumber = 1,
  String templateCode = 'DAT_L2_FORM_C',
}) => Navigator.of(context).push<Uint8List>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => GuidedCaptureScreen(
      token: token,
      mode: mode,
      front: front,
      pageNumber: pageNumber,
      templateCode: templateCode,
    ),
  ),
);

class GuidedCaptureScreen extends StatefulWidget {
  final String token, mode, templateCode;
  final bool front;
  final int pageNumber;
  final ScanCameraController? camera;
  final Future<Map<String, dynamic>> Function(Uint8List)? checkFrame;
  final DateTime Function()? now;
  const GuidedCaptureScreen({
    super.key,
    required this.token,
    required this.mode,
    this.front = false,
    this.pageNumber = 1,
    this.templateCode = 'DAT_L2_FORM_C',
    this.camera,
    this.checkFrame,
    this.now,
  });
  @override
  State<GuidedCaptureScreen> createState() => _GuidedCaptureScreenState();
}

class _GuidedCaptureScreenState extends State<GuidedCaptureScreen>
    with WidgetsBindingObserver {
  late final ScanCameraController _camera;
  final CaptureStabilityGate _gate = CaptureStabilityGate();
  Timer? _timer;
  bool _checking = false, _taking = false, _auto = true, _paused = false;
  bool _changingLight = false;
  DateTime? _autoCheckAfter;
  String _message = 'Opening camera...';
  int? _lastSequence;
  int _stale = 0;
  int _session = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _camera = widget.camera ?? createScanCamera();
    _camera.addListener(_changed);
    _timer = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => _check(),
    );
    _open();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _open({String? deviceId}) async {
    _session++;
    _changingLight = false;
    _autoCheckAfter = null;
    _gate.reset();
    _lastSequence = null;
    _stale = 0;
    if (mounted) setState(() => _message = 'Opening camera...');
    await _camera.open(deviceId: deviceId, front: widget.front);
    if (mounted)
      setState(
        () => _message =
            _camera.error ??
            'Fit the whole paper in view. Hold steady for auto-capture.',
      );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A first-time permission dialog makes the app inactive. Do not cancel the
    // camera request that is waiting for the user's permission.
    if (state == AppLifecycleState.inactive && _camera.starting) return;
    if (state == AppLifecycleState.resumed && !_paused) return;
    _session++;
    _gate.reset();
    if (state == AppLifecycleState.resumed) {
      _paused = false;
      _open(deviceId: _camera.selectedId);
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _paused = true;
      unawaited(_camera.close());
    }
  }

  Future<void> _check() async {
    if (_checking ||
        _taking ||
        _changingLight ||
        (_autoCheckAfter != null &&
            (widget.now ?? DateTime.now)().isBefore(_autoCheckAfter!)) ||
        _paused ||
        !_auto ||
        !_camera.ready ||
        !(ModalRoute.of(context)?.isCurrent ?? true))
      return;
    final session = _session;
    _checking = true;
    try {
      final frame = await _camera.previewFrame();
      if (!mounted || session != _session) return;
      if (frame == null) {
        _gate.reset();
        _stale++;
        setState(
          () => _message = _stale >= 4
              ? 'No camera frames. Tap Reconnect.'
              : 'Waiting for a clear camera frame...',
        );
        return;
      }
      _stale = frame.sequence == _lastSequence ? _stale + 1 : 0;
      _lastSequence = frame.sequence;
      if (_stale > 0) {
        _gate.reset();
        setState(
          () => _message = _stale >= 4
              ? 'Camera preview paused. Tap Reconnect.'
              : 'Waiting for a new camera frame...',
        );
        return;
      }
      final data =
          await (widget.checkFrame?.call(frame.bytes) ??
              CameraScanService.check(
                token: widget.token,
                mode: widget.mode,
                bytes: frame.bytes,
                pageNumber: widget.pageNumber,
                templateCode: widget.templateCode,
              ));
      if (!mounted || session != _session || !_auto || _paused) return;
      final capture = _gate.observe(data, (widget.now ?? DateTime.now)());
      setState(() => _message = data['message']?.toString() ?? 'Hold steady.');
      if (capture) await _takePhoto();
    } catch (e) {
      _gate.reset();
      if (mounted && session == _session)
        setState(
          () => _message =
              'Cannot check the camera yet. Check the connection, or use Capture now. '
              '${e.toString().replaceFirst('Bad state: ', '')}',
        );
    } finally {
      _checking = false;
    }
  }

  Future<void> _takePhoto() async {
    if (_taking || _changingLight || !_camera.ready) return;
    setState(() {
      _taking = true;
      _message = 'Capturing full-quality photo...';
    });
    try {
      final bytes = await _camera.capture();
      if (!mounted) return;
      _timer?.cancel();
      await _camera.close();
      if (mounted) Navigator.of(context).pop(bytes);
    } catch (e) {
      _gate.reset();
      if (mounted)
        setState(() {
          _taking = false;
          _message = 'Capture failed. Reconnect and try again. $e';
        });
    }
  }

  Future<void> _toggleTorch() async {
    if (_taking || _changingLight || !_camera.ready) return;
    final session = ++_session;
    _gate.reset();
    setState(() => _changingLight = true);
    try {
      await _camera.setTorch(!_camera.torchEnabled);
      if (!mounted || session != _session) return;
      _message = _camera.torchEnabled
          ? 'Flashlight ON. Avoid glare on the paper; hold steady.'
          : 'Flashlight OFF. Hold steady for auto-capture.';
    } catch (e) {
      if (!mounted || session != _session) return;
      _message = _camera.ready
          ? (e is StateError
                ? e.message.toString()
                : 'Could not change the flashlight. Try again.')
          : (_camera.error ?? 'Flashlight unavailable. Tap Reconnect.');
    } finally {
      if (mounted && session == _session) {
        // Ignore readiness from before the lighting change, including any
        // request that was already in flight. Allow exposure to settle first.
        _session++;
        _gate.reset();
        _lastSequence = null;
        _stale = 0;
        _autoCheckAfter = (widget.now ?? DateTime.now)().add(
          const Duration(milliseconds: 900),
        );
        setState(() => _changingLight = false);
      }
    }
  }

  @override
  void dispose() {
    _session++;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _camera.removeListener(_changed);
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.adminBackground,
    appBar: AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.adminPrimary,
      foregroundColor: Colors.white,
      elevation: 0,
      titleSpacing: 20,
      title: Row(
        children: [
          const Text(
            'EvalSmart',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 1,
            height: 22,
            color: Colors.white54,
          ),
          const SizedBox(width: 12),
          const Text(
            'Instructor Portal',
            style: TextStyle(
              color: Color(0xFFEDC8D0),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
    body: SafeArea(
      child: Container(
        color: AppColors.adminBackground,
        child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.adminPrimarySoft,
                    foregroundColor: AppColors.adminPrimary,
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.mode == 'academic'
                            ? 'Academic OMR Scanner'
                            : 'OSAS Auto-capture — Page ${widget.pageNumber}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.adminText,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Scan student answer sheets using your webcam',
                        style: TextStyle(
                          color: AppColors.adminTextMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Row(
              children: [
                if (_camera.options.length > 1)
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_camera.selectedId),
                      initialValue:
                          _camera.options.any((o) => o.id == _camera.selectedId)
                          ? _camera.selectedId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        labelText: 'Camera',
                        border: OutlineInputBorder(),
                      ),
                      items: _camera.options
                          .map(
                            (o) => DropdownMenuItem(
                              value: o.id,
                              child: Text(
                                o.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _taking || _changingLight || _camera.starting
                          ? null
                          : (id) => _open(deviceId: id),
                    ),
                  )
                else
                  const Spacer(),
                IconButton(
                  tooltip: 'Reconnect',
                  color: AppColors.adminPrimary,
                  onPressed: _taking || _changingLight || _camera.starting
                      ? null
                      : () => _open(deviceId: _camera.selectedId),
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Rotate',
                  color: AppColors.adminPrimary,
                  onPressed: _taking || _changingLight || !_camera.ready
                      ? null
                      : () {
                          _session++;
                          _gate.reset();
                          _camera.rotate();
                        },
                  icon: const Icon(Icons.rotate_90_degrees_ccw),
                ),
                if (_camera.supportsTorch)
                  IconButton(
                    tooltip: _camera.torchEnabled
                        ? 'Flashlight ON'
                        : 'Flashlight OFF',
                    isSelected: _camera.torchEnabled,
                    color: _camera.torchEnabled
                        ? Colors.amber
                        : AppColors.adminPrimary,
                    onPressed: _taking || _changingLight || !_camera.ready
                        ? null
                        : _toggleTorch,
                    icon: _changingLight
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _camera.torchEnabled
                                ? Icons.flashlight_on
                                : Icons.flashlight_off,
                          ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                key: const ValueKey('camera-viewfinder'),
                // Keep the web scanner's existing portrait container. Native
                // camera frames use their exact aspect ratio, without bars.
                aspectRatio: _camera.ready && !kIsWeb
                    ? _camera.previewAspectRatio
                    : 3 / 4,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.adminPrimary,
                      width: 3,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: Colors.black,
                        child: _camera.ready
                            ? _camera.fittedPreview()
                            : Center(
                                child: _camera.starting
                                    ? const CircularProgressIndicator(
                                        color: Colors.white,
                                      )
                                    : Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Text(
                                          _camera.error ??
                                              'Camera unavailable.',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                              ),
                      ),
                    const IgnorePointer(
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: DecoratedBox(
                          key: ValueKey('camera-guide'),
                          decoration: BoxDecoration(
                            border: Border.fromBorderSide(
                              BorderSide(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ),
                    ),
                      Positioned(
                        top: 14,
                        left: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.adminPrimary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            !kIsWeb &&
                                    _camera.ready &&
                                    _camera.previewAspectRatio > 1
                                ? 'LANDSCAPE - FULL FRAME'
                                : 'PORTRAIT - FULL FRAME',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(18, 12, 18, 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.adminDangerSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.adminDanger.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.adminDanger,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _camera.error ?? _message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.adminText,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Wrap(
              spacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: _auto,
                      activeThumbColor: AppColors.adminPrimary,
                      onChanged: _taking || _changingLight
                          ? null
                          : (value) {
                              _session++;
                              _gate.reset();
                              setState(() => _auto = value);
                            },
                    ),
                    const Text(
                      'Auto-capture',
                      style: TextStyle(
                        color: AppColors.adminText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: _camera.ready && !_taking && !_changingLight
                      ? _takePhoto
                      : null,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture now'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                if (_taking)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: AppColors.adminPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
  );
}
