import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'scan_camera.dart';

class PlatformScanCamera extends ScanCameraController {
  static const _channel = MethodChannel('evalsmart/scan_camera');
  int? _texture;
  int _generation = 0;

  Future<void> _closeNative() => _channel
      .invokeMethod<void>('close')
      .timeout(const Duration(seconds: 3))
      .catchError((_) {});

  @override
  Future<void> open({String? deviceId, bool front = false}) async {
    if (starting) return;
    final generation = ++_generation;
    starting = true;
    ready = false;
    supportsTorch = false;
    torchEnabled = false;
    torchChanging = false;
    error = null;
    notifyListeners();
    try {
      await _closeNative();
      final data = await _channel
          .invokeMapMethod<String, dynamic>('open', {
            'deviceId': deviceId,
            'front': front,
          })
          .timeout(const Duration(seconds: 12));
      if (generation != _generation) return;
      _texture = (data?['textureId'] as num?)?.toInt();
      width = (data?['width'] as num?)?.toInt() ?? 1280;
      height = (data?['height'] as num?)?.toInt() ?? 720;
      sensorTurns = ((data?['rotation'] as num?)?.toInt() ?? 90) ~/ 90;
      selectedId = data?['deviceId']?.toString();
      supportsTorch = data?['supportsTorch'] == true;
      options = (data?['cameras'] as List? ?? [])
          .whereType<Map>()
          .map((row) => ScanCameraOption('${row['id']}', '${row['label']}'))
          .toList();
      ready = _texture != null;
      if (!ready) throw StateError('Camera returned no preview.');
    } catch (e) {
      if (generation != _generation) return;
      await _closeNative();
      error = e is MissingPluginException
          ? 'Rebuild the mobile app to enable the new live camera.'
          : e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (generation == _generation) {
        starting = false;
        notifyListeners();
      }
    }
  }

  @override
  Future<void> close() async {
    _generation++;
    ready = false;
    starting = false;
    _texture = null;
    supportsTorch = false;
    torchEnabled = false;
    torchChanging = false;
    await _closeNative();
  }

  @override
  Future<void> setTorch(bool enabled) async {
    if (!ready || !supportsTorch) {
      throw StateError('This camera has no flashlight control.');
    }
    if (torchChanging) return;
    final generation = _generation;
    torchChanging = true;
    notifyListeners();
    try {
      final applied = await _channel
          .invokeMethod<bool>('torch', {'enabled': enabled})
          .timeout(const Duration(seconds: 8));
      if (generation != _generation) return;
      if (applied != enabled) {
        throw StateError('Flashlight could not be changed. Try again.');
      }
      torchEnabled = enabled;
    } on TimeoutException {
      // Close/reopen only this still-current camera session, resetting the
      // lamp. A flash timeout must not strand a healthy scanner as unavailable.
      if (generation != _generation) return;
      await open(deviceId: selectedId);
      throw StateError(
        ready
            ? 'Flashlight did not respond. Camera reconnected with the light OFF. You can continue scanning.'
            : 'Flashlight did not respond. Tap Reconnect to restore the camera.',
      );
    } on PlatformException catch (e) {
      if (generation != _generation) return;
      if (e.code == 'CAMERA_TORCH_CLOSED') {
        await open(deviceId: selectedId);
        throw StateError(
          ready
              ? 'Flashlight failed. Camera reconnected with the light OFF. You can continue scanning.'
              : 'Flashlight failed. Tap Reconnect to restore the camera.',
        );
      }
      throw StateError(
        'Flashlight could not be changed: ${e.message ?? e.code}. '
        'Camera preview is still available.',
      );
    } finally {
      if (generation == _generation) {
        torchChanging = false;
        notifyListeners();
      }
    }
  }

  @override
  Future<ScanPreviewFrame?> previewFrame() async {
    final data = await _channel
        .invokeMapMethod<String, dynamic>('preview')
        .timeout(const Duration(seconds: 3));
    final bytes = data?['bytes'];
    if (bytes is! Uint8List) return null;
    return ScanPreviewFrame(bytes, (data?['sequence'] as num?)?.toInt() ?? 0);
  }

  @override
  Future<Uint8List> capture() async {
    final generation = _generation;
    try {
      final bytes = await _channel
          .invokeMethod<Uint8List>('capture', {'rotation': turns * 90})
          .timeout(const Duration(seconds: 10));
      if (bytes == null || bytes.isEmpty)
        throw StateError('Camera returned no photo.');
      return bytes;
    } catch (_) {
      if (generation == _generation) {
        await close();
        // close may finish after the screen was disposed or reopened.
        if (_generation == generation + 1) {
          error = 'Photo capture failed. Tap Reconnect and try again.';
          notifyListeners();
        }
      }
      rethrow;
    }
  }

  @override
  Widget preview() =>
      _texture == null ? const SizedBox() : Texture(textureId: _texture!);

  @override
  void dispose() {
    unawaited(close());
    super.dispose();
  }
}
