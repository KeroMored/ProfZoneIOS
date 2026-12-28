import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('إضافة طلاب'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.group_add,
                    color: Theme.of(context).primaryColor,
                    size: 36,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'إضافة طلاب للمجموعة',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        groupName,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[600],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            Text(
              'اختر طريقة إضافة الطلاب للمجموعة',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 32),
            
            // Option 0: Select from the teacher's own students (multi-select)
            _buildOptionCard(
              context: context,
              icon: Icons.checklist_rounded,
              title: 'اختر من طلابك',
              subtitle: 'حدد عدة طلاب وأضفهم مرة واحدة',
              color: Colors.teal,
              onTap: () => _navigateToSelectExisting(context),
            ),

            const SizedBox(height: 16),

            // Option 1: Add Single Student
            _buildOptionCard(
              context: context,
              icon: Icons.person_add_alt_1,
              title: 'إضافة طالب واحد',
              subtitle: 'أدخل بيانات طالب جديد وأضفه للمجموعة',
              color: Colors.blue,
              onTap: () => _navigateToAddSingle(context),
            ),
            
            const SizedBox(height: 16),
            
            // Option 2: Import Excel
            _buildOptionCard(
              context: context,
              icon: Icons.upload_file,
              title: 'استيراد من Excel',
              subtitle: 'رفع ملف Excel يحتوي على عدة طلاب',
              color: Colors.green,
              onTap: () => _navigateToImportExcel(context),
            ),
            
            const SizedBox(height: 16),
            
            // Option 3: Transfer from Another Group
            _buildOptionCard(
              context: context,
              icon: Icons.swap_horiz,
              title: 'نقل من مجموعة أخرى',
              subtitle: 'ابحث عن طالب أو امسح QR للنقل',
              color: Colors.purple,
              onTap: () => _navigateToTransferStudent(context),
            ),
            
            const SizedBox(height: 16),
            
            // Option 4: Copy Students from Another Group
            _buildOptionCard(
              context: context,
              icon: Icons.copy_all_rounded,
              title: 'نسخ طلاب مجموعة أخرى',
              subtitle: 'إضافة الطلاب لهذه المجموعة مع بقائهم في مجموعتهم',
              color: Colors.orange,
              onTap: () => _navigateToCopyFromGroup(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[900],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 18,
              color: Colors.grey[400],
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

