import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Displays a circular user avatar from either a network URL, a base64 data URI,
/// raw memory bytes, or a default person icon fallback.
class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final Uint8List? previewBytes;
  final double size;
  final bool isLoggedIn;
  final Color? borderColor;

  const UserAvatar({
    super.key,
    this.photoUrl,
    this.previewBytes,
    this.size = 88,
    this.isLoggedIn = true,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor ?? AppConstants.primaryLight,
          width: 3,
        ),
      ),
      child: ClipOval(child: _buildInner()),
    );
  }

  Widget _buildInner() {
    if (previewBytes != null) {
      return Image.memory(
        previewBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackIcon(),
      );
    }

    final url = photoUrl?.trim();
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('data:image')) {
        final commaIdx = url.indexOf(',');
        if (commaIdx != -1) {
          try {
            final bytes = base64Decode(url.substring(commaIdx + 1));
            return Image.memory(
              bytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallbackIcon(),
            );
          } catch (_) {
            return _fallbackIcon();
          }
        }
      }

      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackIcon(),
      );
    }

    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Icon(
      isLoggedIn ? Icons.person : Icons.person_outline,
      size: size * 0.58,
      color: AppConstants.primary,
    );
  }
}
