import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../config/theme/app_colors.dart';
import 'student_ui.dart';

/// بطاقة كود الطالب: نفس مُولّد الـ QR المستخدم في التطبيق (QrImageView على
/// `studentCode`)، معروضة بشكل هادي جوه كارت أبيض بحواف رفيعة.
///
/// مستخدمة في صفحة الإعدادات وفي نافذة «رمز QR الخاص بك» — نفس الكود، شكل
/// واحد، ومفيش مولّد تاني.
class StudentQrCard extends StatelessWidget {
  final String? studentCode;
  final double size;
  final bool showHint;

  const StudentQrCard({
    super.key,
    required this.studentCode,
    this.size = 168,
    this.showHint = true,
  });

  @override
  Widget build(BuildContext context) {
    final code = studentCode?.trim() ?? '';
    final hasCode = code.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: StudentUi.card(),
          child: hasCode
              ? QrImageView(
                  data: code,
                  version: QrVersions.auto,
                  size: size,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                )
              : SizedBox(
                  width: size,
                  height: size,
                  child: const Icon(
                    Icons.qr_code_2_rounded,
                    size: 64,
                    color: AppColors.textDisabled,
                  ),
                ),
        ),
        if (hasCode) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 2,
                height: 1.2,
              ),
            ),
          ),
        ],
        if (showHint) ...[
          const SizedBox(height: 8),
          Text(
            'امسح الكود ده لتسجيل حضورك',
            textAlign: TextAlign.center,
            style: StudentUi.meta,
          ),
        ],
      ],
    );
  }
}
