import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { gallery, camera }

/// A photo the user picked, already in memory (works on phone and web alike).
class PickedPhoto {
  final Uint8List bytes;
  final String filename;

  const PickedPhoto({required this.bytes, required this.filename});
}

/// Lets the user choose a photo. An interface so screens and blocs can be
/// tested without the platform's photo chooser.
abstract class PhotoPicker {
  /// Phones and tablets only: the camera is not offered on web and desktop.
  bool get supportsCamera;

  /// The chosen photo, or null when the user backed out.
  Future<PickedPhoto?> pick(PhotoSource source);
}

class ImagePickerPhotoPicker implements PhotoPicker {
  final ImagePicker _picker = ImagePicker();

  @override
  bool get supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    // A profile photo does not need a camera-sized file: at most 1024 px at
    // quality 80 keeps it well under the API's size limit and quick to upload.
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (file == null) return null;

    return PickedPhoto(bytes: await file.readAsBytes(), filename: file.name);
  }
}
