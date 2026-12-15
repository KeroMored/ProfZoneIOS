import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'add_single_student_screen.dart';
import 'import_excel_students_screen.dart';
import 'link_existing_student_screen.dart';
import '../../../../config/theme/app_colors.dart';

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
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('إضافة طالب'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                const Text(
                  'اختر طريقة الإضافة',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'يمكنك إضافة طالب جديد أو ربط طالب موجود',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                // Option 1: إضافة طالب جديد
                _buildOptionCard(
                  context: context,
                  icon: Icons.person_add,
                  iconColor: Colors.blue,
                  title: 'إضافة طالب جديد',
                  subtitle: 'إدخال بيانات طالب جديد كاملة',
                  onTap: () => _navigateToAddNewStudent(context),
                ),

                const SizedBox(height: 16),

                // Option 2: ربط طالب موجود
                _buildOptionCard(
                  context: context,
                  icon: Icons.link,
                  iconColor: Colors.green,
                  title: 'ربط طالب موجود',
                  subtitle: 'أدخل كود الطالب (6 أرقام) لربطه',
                  onTap: () => _navigateToLinkExistingStudent(context),
                ),

                const SizedBox(height: 16),

                // Option 3: استيراد من Excel
                _buildOptionCard(
                  context: context,
                  icon: Icons.upload_file,
                  iconColor: Colors.orange,
                  title: 'استيراد من Excel',
                  subtitle: 'رفع ملف Excel يحتوي على بيانات عدة طلاب',
                  onTap: () => _navigateToImportExcel(context),
                ),

                const SizedBox(height: 24),

                // Help text
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[100]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'الطالب الموجود يمكنه استخدام نفس الكود مع عدة مدرسين',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blue[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 16),

              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Arrow
              Icon(
                Icons.arrow_forward_ios,
                size: 20,
                color: Colors.grey[400],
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
