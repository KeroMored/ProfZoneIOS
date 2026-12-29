import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

import '../../../students/presentation/screens/add_single_student_screen.dart';
import '../../../students/presentation/screens/import_excel_students_screen.dart';
import '../../../students/data/models/student_model.dart';
import '../screens/transfer_student_screen.dart';
import '../screens/copy_students_from_group_screen.dart';
import '../screens/select_existing_students_screen.dart';

class AddStudentsToGroupDialog extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String teacherId;

  const AddStudentsToGroupDialog({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.teacherId,
  });

  @override
  Widget build(BuildContext context) {
    return TeacherDialogShell(
      title: 'إضافة طلاب',
      subtitle: groupName,
      icon: Icons.group_add_rounded,
      tone: TeacherTone.brand,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeacherOptionTile(
            icon: Icons.checklist_rounded,
            title: 'اختر من طلابك',
            subtitle: 'حدد عدة طلاب وأضفهم مرة واحدة',
            tone: TeacherTone.accent,
            onTap: () {
              Navigator.pop(context);
              _navigateToSelectExisting(context);
            },
          ),
          SizedBox(height: context.h(1.2)),
          TeacherOptionTile(
            icon: Icons.person_add_alt_1_rounded,
            title: 'إضافة طالب واحد',
            subtitle: 'أدخل بيانات طالب جديد وأضفه للمجموعة',
            tone: TeacherTone.brand,
            onTap: () {
              Navigator.pop(context);
              _navigateToAddSingle(context);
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
              _navigateToImportExcel(context);
            },
          ),
          SizedBox(height: context.h(1.2)),
          TeacherOptionTile(
            icon: Icons.swap_horiz_rounded,
            title: 'نقل من مجموعة أخرى',
            subtitle: 'ابحث عن طالب أو امسح QR للنقل',
            tone: TeacherTone.brand,
            onTap: () {
              Navigator.pop(context);
              _navigateToTransferStudent(context);
            },
          ),
          SizedBox(height: context.h(1.2)),
          TeacherOptionTile(
            icon: Icons.copy_all_rounded,
            title: 'نسخ طلاب مجموعة أخرى',
            subtitle: 'إضافة الطلاب لهذه المجموعة مع بقائهم في مجموعتهم',
            tone: TeacherTone.warm,
            onTap: () {
              Navigator.pop(context);
              _navigateToCopyFromGroup(context);
            },
          ),
        ],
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
          groupId: groupId,      // ← تمرير الـ groupId
          groupName: groupName,  // ← تمرير الـ groupName
        ),
      ),
    );
    
    if (result != null && result is StudentModel) {
      if (!context.mounted) return;
      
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
          groupId: groupId,      // ← تمرير الـ groupId
          groupName: groupName,  // ← تمرير الـ groupName
        ),
      ),
    );
    
    if (result != null && result is int && result > 0) {
      if (!context.mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ تم إضافة $result طالب للمجموعة'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _navigateToTransferStudent(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransferStudentScreen(
          targetGroupId: groupId,
          targetGroupName: groupName,
          teacherId: teacherId,
        ),
      ),
    );
  }

  void _navigateToCopyFromGroup(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CopyStudentsFromGroupScreen(
          targetGroupId: groupId,
          targetGroupName: groupName,
          teacherId: teacherId,
        ),
      ),
    );
  }
}

