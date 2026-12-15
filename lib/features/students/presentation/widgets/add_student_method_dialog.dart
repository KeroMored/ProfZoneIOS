import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../config/theme/app_colors.dart';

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
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.person_add,
                    color: Theme.of(context).primaryColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    'إضافة طلاب',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                     
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            Text(
              'اختر طريقة إضافة الطلاب',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Option 1: Add Single Student
            _buildOptionCard(
              context: context,
              icon: Icons.person_add_alt_1,
              title: 'إضافة طالب واحد',
              subtitle: 'أدخل بيانات طالب واحد يدوياً',
              color: Colors.blue,
              onTap: () {
                Navigator.pop(context);
                onAddSingle();
              },
            ),
            
            const SizedBox(height: 16),
            
            // Option 2: Import Excel
            _buildOptionCard(
              context: context,
              icon: Icons.upload_file,
              title: 'استيراد من Excel',
              subtitle: 'رفع ملف Excel يحتوي على عدة طلاب',
              color: Colors.green,
              onTap: () {
                Navigator.pop(context);
                onImportExcel();
              },
            ),
            
            // Show group options only if callbacks are provided
            if (onTransferFromGroup != null) ...[
              const SizedBox(height: 16),
              _buildOptionCard(
                context: context,
                icon: Icons.swap_horiz,
                title: 'نقل من مجموعة أخرى',
                subtitle: 'ابحث عن طالب أو امسح QR للنقل',
                color: Colors.purple,
                onTap: () {
                  Navigator.pop(context);
                  onTransferFromGroup!();
                },
              ),
            ],
            
            if (onCopyFromGroup != null) ...[
              const SizedBox(height: 16),
              _buildOptionCard(
                context: context,
                icon: Icons.copy_all_rounded,
                title: 'نسخ طلاب مجموعة أخرى',
                subtitle: 'إضافة الطلاب مع بقائهم في مجموعتهم',
                color: Colors.orange,
                onTap: () {
                  Navigator.pop(context);
                  onCopyFromGroup!();
                },
              ),
            ],
            
            const SizedBox(height: 16),
            
            // Download Template Button
            TextButton.icon(
              onPressed: () {
                // TODO: Download Excel template
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('قريباً - تحميل نموذج Excel'),
                  ),
                );
              },
              icon: const Icon(Icons.download, size: 18),
              label: const Text('تحميل نموذج Excel'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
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
                      color: AppColors.textSecondary,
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
}

