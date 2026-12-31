import 'dart:convert';
import 'package:firebase_storage/firebase_storage.dart';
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

/// Handles picking recipe photos from camera or photo library and uploading
/// them to Firebase Storage (with a compact data-URI fallback when offline).
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<PickedRecipePhoto?> pickPhoto(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1400,
      maxHeight: 1400,
      imageQuality: 82,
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
    if (useCloud && cookbookId.trim().isNotEmpty) {
      try {
        final fileName = 'recipe_${DateTime.now().millisecondsSinceEpoch}.${photo.extension}';
        final ref = FirebaseStorage.instance
            .ref()
            .child('cookbooks')
            .child(cookbookId)
            .child('recipes')
            .child(fileName);
        final snapshot = await ref.putData(
          photo.bytes,
          SettableMetadata(contentType: photo.mimeType),
        );
        final downloadUrl = await snapshot.ref.getDownloadURL();
        return PhotoUploadResult(url: downloadUrl, uploadedToCloud: true);
      } catch (e) {
        return PhotoUploadResult(
          errorMessage: 'Cloud upload failed (check Firebase Storage rules): $e',
        );
      }
    }

    // Offline / local fallback: store compact inline data URI.
    if (photo.bytes.lengthInBytes > 900 * 1024) {
      return const PhotoUploadResult(
        errorMessage: 'That photo is too large for offline storage. Try a smaller image.',
      );
    }
    final dataUri = 'data:${photo.mimeType};base64,${base64Encode(photo.bytes)}';
    return PhotoUploadResult(url: dataUri, uploadedToCloud: false);
  }
}
