import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Image bytes and file extension returned by [pickAvatarImage].
class PickedAvatar {
  final Uint8List bytes;
  final String extension;

  const PickedAvatar({required this.bytes, required this.extension});
}

/// Prompts the user to pick a profile photo from Gallery or Camera.
Future<PickedAvatar?> pickAvatarImage(BuildContext context) async {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              isAr ? 'اختر صورة الملف الشخصي' : 'Choose Profile Photo',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.photo_library_outlined,
              color: AppConstants.primary,
            ),
            title: Text(isAr ? 'المعرض' : 'Gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(
              Icons.camera_alt_outlined,
              color: AppConstants.primary,
            ),
            title: Text(isAr ? 'الكاميرا' : 'Camera'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (source == null) return null;

  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 85,
  );
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  final ext = file.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
  return PickedAvatar(bytes: bytes, extension: ext);
}
