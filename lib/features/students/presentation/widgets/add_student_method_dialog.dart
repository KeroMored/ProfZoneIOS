import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

class AddStudentMethodDialog extends StatelessWidget {
  final VoidCallback onAddSingle;
  final VoidCallback onImportExcel;
  final VoidCallback? onTransferFromGroup;
  final VoidCallback? onCopyFromGroup;

  const AddStudentMethodDialog({
    super.key,
    required this.onAddSingle,
    required this.onImportExcel,
    this.onTransferFromGroup,
    this.onCopyFromGroup,
  });

  @override
  Widget build(BuildContext context) {
    return TeacherDialogShell(
      title: 'إضافة طلاب',
      subtitle: 'اختر طريقة إضافة الطلاب',
      icon: Icons.person_add_rounded,
      tone: TeacherTone.brand,
      actions: [
        Expanded(
          child: TeacherButton(
            label: 'تحميل نموذج Excel',
            icon: Icons.download_rounded,
            style: TeacherButtonStyle.ghost,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريباً - تحميل نموذج Excel')),
              );
            },
          ),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeacherOptionTile(
            icon: Icons.person_add_alt_1_rounded,
            title: 'إضافة طالب واحد',
            subtitle: 'أدخل بيانات طالب واحد يدوياً',
            tone: TeacherTone.brand,
            onTap: () {
              Navigator.pop(context);
              onAddSingle();
            },
          ),
          SizedBox(height: context.h(1.2)),
          TeacherOptionTile(
            icon: Icons.upload_file_rounded,
            title: 'استيراد من Excel',
            subtitle: 'رفع ملف Excel يحتوي على عدة طلاب',
            tone: TeacherTone.neutral,
            onTap: () {
              Navigator.pop(context);
              onImportExcel();
            },
          ),
          if (onTransferFromGroup != null) ...[
            SizedBox(height: context.h(1.2)),
            TeacherOptionTile(
              icon: Icons.swap_horiz_rounded,
              title: 'نقل من مجموعة أخرى',
              subtitle: 'ابحث عن طالب أو امسح QR للنقل',
              tone: TeacherTone.brand,
              onTap: () {
                Navigator.pop(context);
                onTransferFromGroup!();
              },
            ),
          ],
          if (onCopyFromGroup != null) ...[
            SizedBox(height: context.h(1.2)),
            TeacherOptionTile(
              icon: Icons.copy_all_rounded,
              title: 'نسخ طلاب مجموعة أخرى',
              subtitle: 'إضافة الطلاب مع بقائهم في مجموعتهم',
              tone: TeacherTone.warm,
              onTap: () {
                Navigator.pop(context);
                onCopyFromGroup!();
              },
            ),
          ],
        ],
      ),
    );
  }
}
