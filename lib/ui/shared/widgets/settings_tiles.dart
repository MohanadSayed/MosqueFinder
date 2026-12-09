import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Uppercase section header shared across Profile and Settings screens.
class SettingsSectionHeader extends StatelessWidget {
  final String title;

  const SettingsSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isDark
              ? AppConstants.darkTextSecondary
              : AppConstants.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Standard icon-title-subtitle tile with an optional tap action and chevron.
class SettingsActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SettingsActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chevronColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.textSecondary;

    return ListTile(
      leading: Icon(icon, color: AppConstants.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing:
          trailing ??
          (onTap != null
              ? Icon(Icons.chevron_right, color: chevronColor)
              : null),
      onTap: onTap,
    );
  }
}
