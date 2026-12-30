import 'package:flutter/material.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

import '../../../students/presentation/screens/add_single_student_screen.dart';
import '../../../students/presentation/screens/import_excel_students_screen.dart';
import '../../../students/data/models/student_model.dart';
import 'transfer_student_screen.dart';
import 'copy_students_from_group_screen.dart';
import 'select_existing_students_screen.dart';

class AddStudentsToGroupScreen extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String teacherId;

  const AddStudentsToGroupScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.teacherId,
  });

  @override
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
          'إضافة طلاب',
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
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.w(4.5),
          context.h(2),
          context.w(4.5),
          context.h(2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TeacherSurfaceCard(
              rail: false,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: TeacherUi.tint(AppColors.primary),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.16),
                      ),
                    ),
                    child: const Icon(
                      Icons.group_add_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  SizedBox(width: context.w(3.2)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'إضافة طلاب للمجموعة',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          groupName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.h(2)),
            const TeacherSectionLabel('اختر طريقة الإضافة'),
            TeacherOptionTile(
              icon: Icons.checklist_rounded,
              title: 'اختر من طلابك',
              subtitle: 'حدد عدة طلاب وأضفهم مرة واحدة',
              tone: TeacherTone.accent,
              onTap: () => _navigateToSelectExisting(context),
            ),
            SizedBox(height: context.h(1.2)),
            TeacherOptionTile(
              icon: Icons.person_add_alt_1_rounded,
              title: 'إضافة طالب واحد',
              subtitle: 'أدخل بيانات طالب جديد وأضفه للمجموعة',
              tone: TeacherTone.brand,
              onTap: () => _navigateToAddSingle(context),
            ),
            SizedBox(height: context.h(1.2)),
            TeacherOptionTile(
              icon: Icons.upload_file_rounded,
              title: 'استيراد من Excel',
              subtitle: 'رفع ملف Excel يحتوي على عدة طلاب',
              tone: TeacherTone.neutral,
              onTap: () => _navigateToImportExcel(context),
            ),
            SizedBox(height: context.h(1.2)),
            TeacherOptionTile(
              icon: Icons.swap_horiz_rounded,
              title: 'نقل من مجموعة أخرى',
              subtitle: 'ابحث عن طالب أو امسح QR للنقل',
              tone: TeacherTone.brand,
              onTap: () => _navigateToTransferStudent(context),
            ),
            SizedBox(height: context.h(1.2)),
            TeacherOptionTile(
              icon: Icons.copy_all_rounded,
              title: 'نسخ طلاب مجموعة أخرى',
              subtitle: 'إضافة الطلاب لهذه المجموعة مع بقائهم في مجموعتهم',
              tone: TeacherTone.warm,
              onTap: () => _navigateToCopyFromGroup(context),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToSelectExisting(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectExistingStudentsScreen(
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
        ),
      ),
    );

    if (result != null && result is int && result > 0) {
      if (!context.mounted) return;

      Navigator.pop(context, true); // العودة مع نتيجة إيجابية

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ تم إضافة $result طالب للمجموعة'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _navigateToAddSingle(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSingleStudentScreen(
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
        ),
      ),
    );
    
    if (result != null && result is StudentModel) {
      if (!context.mounted) return;
      
      Navigator.pop(context, true); // العودة مع نتيجة إيجابية
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم إضافة الطالب للمجموعة'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _navigateToImportExcel(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImportExcelStudentsScreen(
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
        ),
      ),
    );
    
    if (result != null && result is int && result > 0) {
      if (!context.mounted) return;
      
      Navigator.pop(context, true); // العودة مع نتيجة إيجابية
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ تم إضافة $result طالب للمجموعة'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _navigateToTransferStudent(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransferStudentScreen(
          targetGroupId: groupId,
          targetGroupName: groupName,
          teacherId: teacherId,
        ),
      ),
    );
    
    if (result != null && result == true) {
      if (!context.mounted) return;
      Navigator.pop(context, true); // العودة مع نتيجة إيجابية
    }
  }

  void _navigateToCopyFromGroup(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CopyStudentsFromGroupScreen(
          targetGroupId: groupId,
          targetGroupName: groupName,
          teacherId: teacherId,
        ),
      ),
    );
    
    if (result != null && result is int && result > 0) {
      if (!context.mounted) return;
      
      Navigator.pop(context, true); // العودة مع نتيجة إيجابية
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ تم نسخ $result طالب للمجموعة'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

