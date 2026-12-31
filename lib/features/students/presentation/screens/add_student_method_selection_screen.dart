import 'package:flutter/material.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';
import 'add_single_student_screen.dart';
import 'import_excel_students_screen.dart';
import 'link_existing_student_screen.dart';

/// صفحة اختيار طريقة إضافة الطالب
/// - إضافة طالب جديد
/// - استيراد من Excel
/// - ربط طالب موجود
class AddStudentMethodSelectionScreen extends StatelessWidget {
  final String teacherId;
  final String? groupId;
  final String? groupName;

  const AddStudentMethodSelectionScreen({
    super.key,
    required this.teacherId,
    this.groupId,
    this.groupName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'إضافة طالب',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            context.w(4.5),
            context.h(2),
            context.w(4.5),
            context.h(2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TeacherSectionLabel('اختر طريقة الإضافة'),
              TeacherOptionTile(
                icon: Icons.person_add_alt_1_rounded,
                title: 'إضافة طالب جديد',
                subtitle: 'إدخال بيانات طالب جديد كاملة',
                tone: TeacherTone.brand,
                onTap: () => _navigateToAddNewStudent(context),
              ),
              SizedBox(height: context.h(1.2)),
              TeacherOptionTile(
                icon: Icons.link_rounded,
                title: 'ربط طالب موجود',
                subtitle: 'أدخل كود الطالب (6 أرقام) لربطه',
                tone: TeacherTone.accent,
                onTap: () => _navigateToLinkExistingStudent(context),
              ),
              SizedBox(height: context.h(1.2)),
              TeacherOptionTile(
                icon: Icons.upload_file_rounded,
                title: 'استيراد من Excel',
                subtitle: 'رفع ملف Excel يحتوي على بيانات عدة طلاب',
                tone: TeacherTone.warm,
                onTap: () => _navigateToImportExcel(context),
              ),
              SizedBox(height: context.h(2)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                        gradient: TeacherUi.tint(AppColors.primary),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'الطالب الموجود يمكنه استخدام نفس الكود مع عدة مدرسين',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToAddNewStudent(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSingleStudentScreen(
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
        ),
      ),
    ).then((result) {
      if (context.mounted && result != null) {
        Navigator.pop(context, result);
      }
    });
  }

  void _navigateToLinkExistingStudent(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LinkExistingStudentScreen(
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
        ),
      ),
    ).then((result) {
      if (context.mounted && result != null) {
        Navigator.pop(context, result);
      }
    });
  }

  void _navigateToImportExcel(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImportExcelStudentsScreen(
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
        ),
      ),
    ).then((result) {
      if (context.mounted && result != null) {
        Navigator.pop(context, result);
      }
    });
  }
}
