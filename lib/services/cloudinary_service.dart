import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class CloudinaryService {
  final cloudinary = CloudinaryPublic(
    "dqhpj8gao",
    "Flutter_FinalAgri",
    cache: false,
  );

  final ImagePicker _picker = ImagePicker();

  Future<File?> pickImage() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    return File(file.path);
  }

  Future<String?> uploadImage(File file) async {
    try {
      print("🔵 Uploading image to Cloudinary...");

      final response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(file.path, folder: "Flutter_FinalAgri"),
      );

      print("🟢 Upload SUCCESS → ${response.secureUrl}");
      return response.secureUrl;
    } catch (e) {
      print("🔴 UPLOAD ERROR: $e");
      return null;
    }
  }
}
