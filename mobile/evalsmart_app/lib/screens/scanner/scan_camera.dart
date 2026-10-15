import 'dart:typed_data';
import 'package:flutter/material.dart';

class ScanCameraOption {
  final String id;
  final String label;
  const ScanCameraOption(this.id, this.label);
}

class ScanPreviewFrame {
  final Uint8List bytes;
  final int sequence;
  const ScanPreviewFrame(this.bytes, this.sequence);
}

abstract class ScanCameraController extends ChangeNotifier {
  bool ready = false;
  bool starting = false;
  String? error;
  String? selectedId;
  List<ScanCameraOption> options = [];
  int width = 1280;
  int height = 720;
  int sensorTurns = 0;
  int turns = 0;
  bool supportsTorch = false;
  bool torchEnabled = false;
  bool torchChanging = false;

  double get previewAspectRatio {
    if (width <= 0 || height <= 0) return 3 / 4;
    return (sensorTurns + turns).isOdd ? height / width : width / height;
  }

  Future<void> setTorch(bool enabled) async {
    throw UnsupportedError('This camera has no flashlight control.');
  }

  Future<void> open({String? deviceId, bool front = false});
  Future<void> close();
  Future<ScanPreviewFrame?> previewFrame();
  Future<Uint8List> capture();
  Widget preview();

  void rotate() {
    turns = (turns + 1) % 4;
    notifyListeners();
  }

  Widget fittedPreview() => LayoutBuilder(
    builder: (context, bounds) {
      return Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: RotatedBox(
            quarterTurns: sensorTurns + turns,
            child: SizedBox(
              width: width.toDouble(),
              height: height.toDouble(),
              child: preview(),
            ),
          ),
        ),
      );
    },
  );
}
