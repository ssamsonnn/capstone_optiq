// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'scan_camera.dart';

class PlatformScanCamera extends ScanCameraController {
  final html.VideoElement _video = html.VideoElement();
  late final String _viewType;
  html.MediaStream? _stream;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  int _generation = 0;
  bool _disposed = false;

  PlatformScanCamera() {
    _viewType =
        'evalsmart-guided-camera-${DateTime.now().microsecondsSinceEpoch}';
    _video
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.backgroundColor = '#111111';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (_) => _video);
  }

  @override
  Future<void> open({String? deviceId, bool front = false}) async {
    if (starting || _disposed) return;
    final generation = ++_generation;
    var completionGeneration = generation;
    starting = true;
    ready = false;
    error = null;
    notifyListeners();
    try {
      await _releaseStream();
      if (generation != _generation || _disposed) return;
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (generation != _generation) return;
      final devices = html.window.navigator.mediaDevices;
      if (devices == null)
        throw StateError(
          'Use HTTPS or localhost and allow camera access in the browser.',
        );
      // ONE stream: do not open/close a separate permission camera.
      final request = devices.getUserMedia({
        'audio': false,
        'video': {
          if (deviceId != null)
            'deviceId': {'exact': deviceId}
          else
            'facingMode': {'ideal': front ? 'user' : 'environment'},
          'width': {'ideal': 1920},
          'height': {'ideal': 1080},
          'frameRate': {'ideal': 12, 'max': 20},
        },
      });
      // A timed-out permission request may complete later. Release that late
      // stream instead of leaving the webcam locked after the screen closes.
      request.then((stream) {
        if (generation != _generation) {
          for (final track in stream.getTracks()) {
            track.stop();
          }
        }
      }, onError: (_) {});
      final stream = await request.timeout(const Duration(seconds: 12));
      if (generation != _generation) {
        for (final track in stream.getTracks()) {
          track.stop();
        }
        return;
      }
      _stream = stream;
      _video.srcObject = stream;
      await _video.play().timeout(const Duration(seconds: 5));
      final start = DateTime.now();
      while (_video.videoWidth == 0 || _video.videoHeight == 0) {
        if (generation != _generation) return;
        if (DateTime.now().difference(start).inSeconds >= 5) {
          throw StateError(
            'Camera opened but no video frames arrived. Try Reconnect.',
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      width = _video.videoWidth;
      height = _video.videoHeight;
      final tracks = stream.getVideoTracks();
      selectedId = deviceId;
      if (tracks.isNotEmpty) {
        final settings = tracks.first.getSettings();
        selectedId = settings['deviceId']?.toString() ?? deviceId;
        _subscriptions.add(
          tracks.first.onEnded.listen((_) {
            if (generation != _generation) return;
            ready = false;
            error = 'Camera disconnected. Choose Reconnect or another camera.';
            notifyListeners();
          }),
        );
      }
      final all = await devices.enumerateDevices();
      if (generation != _generation) return;
      options = all
          .where((item) => item.kind == 'videoinput')
          .map(
            (item) => ScanCameraOption(
              item.deviceId ?? '',
              (item.label ?? '').isEmpty
                  ? 'Camera ${item.deviceId}'
                  : item.label!,
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList();
      ready = true;
    } catch (e) {
      if (generation != _generation) return;
      completionGeneration =
          ++_generation; // Invalidates late timed-out streams.
      for (final track in _stream?.getTracks() ?? []) {
        track.stop();
      }
      _stream = null;
      _video.srcObject = null;
      final text = e.toString();
      error = text.contains('NotAllowed')
          ? 'Camera permission denied. Allow it and reconnect.'
          : text.contains('NotReadable')
          ? 'Camera is busy. Close other camera apps, then reconnect.'
          : text.contains('Timeout')
          ? 'Camera did not respond. Reconnect or choose another camera.'
          : text;
    } finally {
      if (completionGeneration == _generation) {
        starting = false;
        if (!_disposed) notifyListeners();
      }
    }
  }

  @override
  Future<void> close() async {
    _generation++;
    starting = false;
    ready = false;
    await _releaseStream();
  }

  Future<void> _releaseStream() async {
    final subscriptions = _subscriptions.toList();
    _subscriptions.clear();
    for (final track in _stream?.getTracks() ?? []) {
      track.stop();
    }
    _stream = null;
    _video.pause();
    _video.srcObject = null;
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  }

  Future<Uint8List> _jpeg({
    required int maxEdge,
    required double quality,
  }) async {
    if (!ready || _video.videoWidth == 0)
      throw StateError('Camera is not ready.');
    final scale = math.min(1.0, maxEdge / math.max(width, height));
    final w = (width * scale).round(), h = (height * scale).round();
    final sideways = turns.isOdd;
    final canvas = html.CanvasElement(
      width: sideways ? h : w,
      height: sideways ? w : h,
    );
    final context = canvas.context2D;
    context.translate(canvas.width! / 2, canvas.height! / 2);
    context.rotate(turns * math.pi / 2);
    context.drawImageScaled(_video, -w / 2, -h / 2, w, h);
    // toBlob avoids a large synchronous base64 string on the UI thread.
    final blob = await canvas
        .toBlob('image/jpeg', quality)
        .timeout(const Duration(seconds: 3));
    final reader = html.FileReader()..readAsArrayBuffer(blob);
    await reader.onLoad.first.timeout(const Duration(seconds: 3));
    final result = reader.result;
    if (result is Uint8List) return result;
    if (result is ByteBuffer) return Uint8List.view(result);
    if (result is List<int>) return Uint8List.fromList(result);
    throw StateError('Browser returned an unreadable camera frame.');
  }

  @override
  Future<ScanPreviewFrame?> previewFrame() async {
    int? sequence;
    try {
      sequence = _video.getVideoPlaybackQuality().totalVideoFrames;
    } catch (_) {
      // Older browsers do not expose frame counts.
    }
    return ScanPreviewFrame(
      await _jpeg(maxEdge: 1600, quality: 0.90),
      sequence ?? (_video.currentTime * 1000).round(),
    );
  }

  @override
  Future<Uint8List> capture() => _jpeg(maxEdge: 3000, quality: 0.97);

  @override
  Widget preview() => HtmlElementView(viewType: _viewType);

  @override
  void dispose() {
    _disposed = true;
    unawaited(close());
    _video.remove();
    super.dispose();
  }
}
