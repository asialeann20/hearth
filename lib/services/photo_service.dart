import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class PickedRecipePhoto {
  const PickedRecipePhoto({
    required this.bytes,
    required this.extension,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String extension;
  final String mimeType;
}

class PhotoUploadResult {
  const PhotoUploadResult({
    this.url,
    this.errorMessage,
    this.uploadedToCloud = false,
  });

  final String? url;
  final String? errorMessage;
  final bool uploadedToCloud;
}

/// Handles picking recipe photos from camera or photo library and encoding
/// them as compact inline data URIs so they sync cleanly via the free Cloud
/// Firestore Spark plan (no Blaze billing / Firebase Storage required).
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Keeps photos safely below Cloud Firestore's 1 MiB document size limit
  /// (leaving generous room for ingredients, steps, stories, and comments).
  static const int maxInlineBytes = 650 * 1024;

  Future<PickedRecipePhoto?> pickPhoto(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 860,
      maxHeight: 860,
      imageQuality: 68,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final lower = file.name.toLowerCase();
    final isPng = lower.endsWith('.png');
    return PickedRecipePhoto(
      bytes: bytes,
      extension: isPng ? 'png' : 'jpg',
      mimeType: isPng ? 'image/png' : 'image/jpeg',
    );
  }

  Future<PhotoUploadResult> uploadRecipePhoto({
    required PickedRecipePhoto photo,
    required String cookbookId,
    required bool useCloud,
  }) async {
    if (photo.bytes.lengthInBytes > maxInlineBytes) {
      final kb = (photo.bytes.lengthInBytes / 1024).round();
      return PhotoUploadResult(
        errorMessage:
            'This photo is $kb KB (max 650 KB on the free plan). Try taking a photo with the camera or choosing a smaller image.',
      );
    }
    final dataUri = 'data:${photo.mimeType};base64,${base64Encode(photo.bytes)}';
    return PhotoUploadResult(url: dataUri, uploadedToCloud: useCloud);
  }
}
