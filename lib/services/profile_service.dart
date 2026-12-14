import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/user_profile.dart';

class ProfileException implements Exception {
  const ProfileException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class ProfileService {
  Future<UserProfile> load();
  Future<UserProfile> save(UserProfile profile);
  Future<UserProfile> uploadPhoto(Uint8List bytes, String extension);
}

class PlatformProfileService implements ProfileService {
  static const _channel = MethodChannel('nekouse/firebase_profile');

  @override
  Future<UserProfile> load() async {
    try {
      final value = await _channel.invokeMethod<Object?>('getProfile');
      return UserProfile.fromMap(value);
    } on PlatformException catch (error) {
      throw ProfileException(_messageForCode(error.code));
    } on FormatException {
      throw const ProfileException('Data profil Firebase tidak valid.');
    }
  }

  @override
  Future<UserProfile> save(UserProfile profile) async {
    try {
      final value = await _channel.invokeMethod<Object?>('saveProfile', {
        'username': profile.username,
        'phone': profile.phone,
        'photoBase64': profile.photoBase64,
      });
      return UserProfile.fromMap(value);
    } on PlatformException catch (error) {
      throw ProfileException(_messageForCode(error.code));
    } on FormatException {
      throw const ProfileException('Data profil Firebase tidak valid.');
    }
  }

  @override
  Future<UserProfile> uploadPhoto(Uint8List bytes, String extension) async {
    try {
      final value = await _channel.invokeMethod<Object?>('uploadProfilePhoto', {
        'bytes': bytes,
        'extension': extension,
      });
      return UserProfile.fromMap(value);
    } on PlatformException catch (error) {
      throw ProfileException(_messageForCode(error.code));
    } on FormatException {
      throw const ProfileException('Data profil Firebase tidak valid.');
    }
  }
}

class MemoryProfileService implements ProfileService {
  MemoryProfileService({
    this.profile = const UserProfile(username: 'willy', phone: '08123456789'),
  });

  UserProfile profile;
  ProfileException? nextFailure;

  @override
  Future<UserProfile> load() async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return profile;
  }

  @override
  Future<UserProfile> save(UserProfile profile) async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return this.profile = profile;
  }

  @override
  Future<UserProfile> uploadPhoto(Uint8List bytes, String extension) async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return profile = UserProfile(
      username: profile.username,
      phone: profile.phone,
      photoBase64: base64Encode(bytes),
    );
  }
}

String _messageForCode(String code) => switch (code) {
  'UNAUTHENTICATED' => 'Sesi login Firebase tidak tersedia.',
  'PERMISSION_DENIED' => 'Akun tidak diizinkan mengakses profil ini.',
  'INVALID_PROFILE' => 'Username atau nomor telepon tidak valid.',
  'INVALID_PHOTO' => 'Format foto tidak didukung.',
  'PHOTO_TOO_LARGE' => 'Ukuran foto terlalu besar. Coba crop lebih kecil.',
  _ => 'Tidak dapat mengakses profil Firebase.',
};
