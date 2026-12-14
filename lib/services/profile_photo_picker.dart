import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class PickedProfilePhoto {
  const PickedProfilePhoto({required this.bytes, required this.extension});

  final Uint8List bytes;
  final String extension;
}

enum ProfilePhotoPickResultType { selected, cancelled, permissionDenied }

class ProfilePhotoPickResult {
  const ProfilePhotoPickResult._(this.type, [this.photo]);

  const ProfilePhotoPickResult.selected(PickedProfilePhoto photo)
    : this._(ProfilePhotoPickResultType.selected, photo);
  const ProfilePhotoPickResult.cancelled()
    : this._(ProfilePhotoPickResultType.cancelled);
  const ProfilePhotoPickResult.permissionDenied()
    : this._(ProfilePhotoPickResultType.permissionDenied);

  final ProfilePhotoPickResultType type;
  final PickedProfilePhoto? photo;
}

abstract class ProfilePhotoPicker {
  Future<ProfilePhotoPickResult> pick();
}

class PlatformProfilePhotoPicker implements ProfilePhotoPicker {
  PlatformProfilePhotoPicker({
    ImagePicker? imagePicker,
    ImageCropper? imageCropper,
  }) : _imagePicker = imagePicker ?? ImagePicker(),
       _imageCropper = imageCropper ?? ImageCropper();

  final ImagePicker _imagePicker;
  final ImageCropper _imageCropper;

  @override
  Future<ProfilePhotoPickResult> pick() async {
    var permission = await Permission.photos.request();
    if (permission.isDenied || permission.isPermanentlyDenied) {
      permission = await Permission.storage.request();
    }
    if (!permission.isGranted && !permission.isLimited) {
      return const ProfilePhotoPickResult.permissionDenied();
    }

    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 82,
      requestFullMetadata: false,
    );
    if (image == null) return const ProfilePhotoPickResult.cancelled();
    final cropped = await _imageCropper.cropImage(
      sourcePath: image.path,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 82,
      maxWidth: 320,
      maxHeight: 320,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Atur Foto Profil',
          toolbarColor: const Color(0xFF8B1E3F),
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: const Color(0xFF8B1E3F),
          cropStyle: CropStyle.circle,
          lockAspectRatio: true,
          hideBottomControls: false,
        ),
      ],
    );
    if (cropped == null) return const ProfilePhotoPickResult.cancelled();
    return ProfilePhotoPickResult.selected(
      PickedProfilePhoto(bytes: await cropped.readAsBytes(), extension: 'jpg'),
    );
  }
}
