import 'scan_camera.dart';
import 'scan_camera_native.dart'
    if (dart.library.html) 'scan_camera_web.dart'
    as platform;

ScanCameraController createScanCamera() => platform.PlatformScanCamera();
