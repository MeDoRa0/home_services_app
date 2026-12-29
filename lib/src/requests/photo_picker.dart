import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => DevicePhotoPicker(ImagePicker()),
);

/// Photos from the device as JPEG files small enough to upload. Methods throw
/// only [PhotoFailure].
abstract interface class PhotoPicker {
  /// At most [limit] photos. Empty when the customer cancels.
  Future<List<Uint8List>> fromGallery({required int limit});

  /// Null when the customer cancels.
  Future<Uint8List?> fromCamera();
}

/// The photo cannot be read, or the app may not use the camera or the gallery.
class PhotoFailure implements Exception {
  const PhotoFailure();
}

class DevicePhotoPicker implements PhotoPicker {
  const DevicePhotoPicker(this._picker);

  static const _maxSide = 1600.0;
  static const _quality = 80;

  final ImagePicker _picker;

  @override
  Future<List<Uint8List>> fromGallery({required int limit}) => _guard(() async {
    final files = await _picker.pickMultiImage(
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
      // The plugin refuses a limit of 1. Some devices ignore the limit.
      limit: limit < 2 ? 2 : limit,
      requestFullMetadata: false,
    );
    return [for (final file in files.take(limit)) await _read(file)];
  });

  @override
  Future<Uint8List?> fromCamera() => _guard(() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
      requestFullMetadata: false,
    );
    return file == null ? null : _read(file);
  });

  Future<Uint8List> _read(XFile file) async =>
      await compute<Uint8List, Uint8List?>(toJpeg, await file.readAsBytes()) ??
      (throw const PhotoFailure());

  Future<T> _guard<T>(Future<T> Function() pick) async {
    try {
      return await pick();
    } on PlatformException {
      throw const PhotoFailure();
    }
  }
}

/// [bytes] as a JPEG file, or null when they are not a picture. The device
/// keeps pictures with transparency, such as screenshots, as PNG.
Uint8List? toJpeg(Uint8List bytes) {
  if (bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) return bytes;
  try {
    final picture = image.decodeImage(bytes);
    if (picture == null) return null;
    // JPEG has no transparency, so it is put on white.
    final flat = image.Image(width: picture.width, height: picture.height)
      ..clear(image.ColorRgb8(255, 255, 255));
    image.compositeImage(flat, picture);
    return image.encodeJpg(flat, quality: DevicePhotoPicker._quality);
  } on Exception {
    return null;
  }
}
