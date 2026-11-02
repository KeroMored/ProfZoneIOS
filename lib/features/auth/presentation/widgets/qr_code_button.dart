import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:go_router/go_router.dart';

class QRCodeButton extends StatelessWidget {
  final String studentId;
  final String studentName;
  final String studentCode;
  final bool isIconButton;

  const QRCodeButton({
    super.key,
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    this.isIconButton = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isIconButton) {
      return IconButton(
        icon: const Icon(Icons.qr_code),
        tooltip: 'Show QR Code',
        onPressed: () => _navigateToQRDisplay(context),
      );
    }

    return ElevatedButton.icon(
      onPressed: () => _navigateToQRDisplay(context),
      icon: const Icon(Icons.qr_code),
      label: const Text('Show QR Code'),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 12,
        ),
      ),
    );
  }

  void _navigateToQRDisplay(BuildContext context) {
    context.push(
      '/student-qr-display',
      extra: {
        'studentId': studentId,
        'studentName': studentName,
        'studentCode': studentCode,
      },
    );
  }
}

