import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';

class FloatingAdminButton extends StatelessWidget {
  final VoidCallback onPressed;

  const FloatingAdminButton({
    super.key,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onPressed,
      backgroundColor: AppColors.primary,
      elevation: 4,
      icon: Icon(Icons.admin_panel_settings, color: Colors.white, size: context.icon(6)),
      label: Text(
        'Admin',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: context.f(3.5),
        ),
      ),
    );
  }
}
