import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:file_picker/file_picker.dart';

class StorageService {
  // Replace with YOUR Cloudinary Cloud Name and Upload Preset!
  static const String cloudName = 'dkzhakzrj';
  static const String uploadPreset =
      'food_bridge_preset'; // Create this in Cloudinary
  final CloudinaryPublic _cloudinary =
      CloudinaryPublic(cloudName, uploadPreset);

  Future<Map<String, dynamic>?> uploadFile({
    required String path,
    required String userId,
    required String fileType, // 'fssai' or 'trustDeed'
  }) async {
    try {
      File file = File(path);
      String fileName =
          '${userId}_${fileType}_${DateTime.now().millisecondsSinceEpoch}';

      CloudinaryResponse response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          file.path,
          resourceType: CloudinaryResourceType.Auto,
          publicId: fileName,
          folder: 'food_bridge_certificates',
        ),
      );

      return {
        'certificateUrl': response.secureUrl,
        'fileName': response.originalFilename,
        'uploadedAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      rethrow;
    }
  }

  Future<FilePickerResult?> pickFile() async {
    return await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );
  }
}
