import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as image;
import 'package:permission_handler/permission_handler.dart';

enum CameraAccess { idle, opening, ready, denied, blocked, unavailable }

final class CaptureCamera extends ChangeNotifier {
  CaptureCamera() {
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_release()),
      onDetach: () => unawaited(_release()),
    );
  }

  late final AppLifecycleListener _lifecycle;
  CameraController? _controller;
  CameraAccess _access = CameraAccess.idle;
  int _generation = 0;
  bool _disposed = false;

  CameraController? get controller => _controller;
  CameraAccess get access => _access;

  Future<void> open(CameraLensDirection direction) async {
    if (_disposed || _access == CameraAccess.opening || _controller != null) {
      return;
    }
    final generation = ++_generation;
    _setAccess(CameraAccess.opening);
    CameraController? pending;
    try {
      final permission = await Permission.camera.request();
      if (_disposed || generation != _generation) return;
      if (!permission.isGranted) {
        _setAccess(
          permission.isPermanentlyDenied || permission.isRestricted
              ? CameraAccess.blocked
              : CameraAccess.denied,
        );
        return;
      }
      final cameras = await availableCameras();
      if (_disposed || generation != _generation) return;
      final camera = cameras
          .where((camera) => camera.lensDirection == direction)
          .firstOrNull;
      if (camera == null) {
        _setAccess(CameraAccess.unavailable);
        return;
      }
      pending = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      await pending.initialize();
      if (_disposed || generation != _generation) return;
      _controller = pending;
      pending = null;
      _setAccess(CameraAccess.ready);
    } on CameraException catch (error) {
      if (_disposed || generation != _generation) return;
      _setAccess(switch (error.code) {
        'CameraAccessDenied' => CameraAccess.denied,
        'CameraAccessDeniedWithoutPrompt' ||
        'CameraAccessRestricted' => CameraAccess.blocked,
        _ => CameraAccess.unavailable,
      });
    } catch (_) {
      if (!_disposed && generation == _generation) {
        _setAccess(CameraAccess.unavailable);
      }
    } finally {
      await pending?.dispose();
    }
  }

  Future<void> closePreview() => _release();

  Future<Uint8List> captureDocument() async {
    final camera = _controller;
    if (camera == null || !camera.value.isInitialized) {
      throw StateError('Camera preview unavailable');
    }

    final frame = Completer<_DocumentFrame>();
    final angle = _rotation(camera);
    await camera.startImageStream((input) {
      if (!frame.isCompleted) {
        frame.complete(_DocumentFrame.fromCamera(input, angle));
      }
    });
    final _DocumentFrame captured;
    try {
      captured = await frame.future.timeout(const Duration(seconds: 4));
    } finally {
      if (camera.value.isStreamingImages) await camera.stopImageStream();
    }
    return compute(_encodeDocument, captured);
  }

  static int _rotation(CameraController camera) {
    final orientation =
        camera.value.lockedCaptureOrientation ?? camera.value.deviceOrientation;
    final deviceAngle = switch (orientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    return (camera.description.sensorOrientation - deviceAngle + 360) % 360;
  }

  void _setAccess(CameraAccess access) {
    _access = access;
    if (!_disposed) notifyListeners();
  }

  Future<void> _release() async {
    _generation++;
    final old = _controller;
    _controller = null;
    if (_access == CameraAccess.ready || _access == CameraAccess.opening) {
      _setAccess(CameraAccess.idle);
    }
    await old?.dispose();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle.dispose();
    unawaited(_release());
    super.dispose();
  }
}

final class _DocumentFrame {
  const _DocumentFrame(
    this.width,
    this.height,
    this.format,
    this.angle,
    this.planes,
  );

  factory _DocumentFrame.fromCamera(CameraImage frame, int angle) =>
      _DocumentFrame(
        frame.width,
        frame.height,
        frame.format.group,
        angle,
        frame.planes
            .map(
              (plane) => _FramePlane(
                Uint8List.fromList(plane.bytes),
                plane.bytesPerRow,
                plane.bytesPerPixel ?? 1,
              ),
            )
            .toList(growable: false),
      );

  final int width;
  final int height;
  final ImageFormatGroup format;
  final int angle;
  final List<_FramePlane> planes;
}

final class _FramePlane {
  const _FramePlane(this.data, this.rowStride, this.pixelStride);

  final Uint8List data;
  final int rowStride;
  final int pixelStride;

  int valueAt(int x, int y) => data[y * rowStride + x * pixelStride];
}

Uint8List _encodeDocument(_DocumentFrame frame) {
  final image.Image decoded;
  if (frame.format == ImageFormatGroup.bgra8888) {
    final plane = frame.planes.single;
    decoded = image.Image.fromBytes(
      width: frame.width,
      height: frame.height,
      bytes: plane.data.buffer,
      rowStride: plane.rowStride,
      numChannels: 4,
      order: image.ChannelOrder.bgra,
    );
  } else if (frame.format == ImageFormatGroup.yuv420 &&
      frame.planes.length == 3) {
    decoded = image.Image(width: frame.width, height: frame.height);
    final [luma, blue, red] = frame.planes;
    for (var y = 0; y < frame.height; y++) {
      for (var x = 0; x < frame.width; x++) {
        final light = 298 * (luma.valueAt(x, y) - 16);
        final u = blue.valueAt(x ~/ 2, y ~/ 2) - 128;
        final v = red.valueAt(x ~/ 2, y ~/ 2) - 128;
        decoded.setPixelRgb(
          x,
          y,
          ((light + 409 * v + 128) >> 8).clamp(0, 255),
          ((light - 100 * u - 208 * v + 128) >> 8).clamp(0, 255),
          ((light + 516 * u + 128) >> 8).clamp(0, 255),
        );
      }
    }
  } else {
    throw UnsupportedError('Camera pixel format unavailable');
  }
  final rotated = frame.angle == 0
      ? decoded
      : image.copyRotate(decoded, angle: frame.angle);
  return image.encodeJpg(rotated, quality: 88);
}
