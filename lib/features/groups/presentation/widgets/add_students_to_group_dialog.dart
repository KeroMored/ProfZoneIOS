import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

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
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(5)),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(context.w(6)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
            // Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(context.w(3)),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(context.w(3)),
                  ),
                  child: Icon(
                    Icons.group_add,
                    color: Theme.of(context).primaryColor,
                    size: context.isMobile ? context.icon(7) : context.icon(6),
                  ),
                ),
                SizedBox(width: context.w(4)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إضافة طلاب',
                        style: TextStyle(
                          fontSize: context.isMobile ? context.f(5.5) : context.f(5),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        groupName,
                        style: TextStyle(
                          fontSize: context.isMobile ? context.f(3.5) : context.f(3.2),
                          color: Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, size: context.isMobile ? context.icon(6) : context.icon(5)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            
            SizedBox(height: context.h(1)),
            Text(
              'اختر طريقة إضافة الطلاب للمجموعة',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.5) : context.f(3.2),
                color: Colors.grey[600],
              ),
            ),
            
            SizedBox(height: context.h(4)),
            
            // ✅ NEW: Option 0: Select from Existing Students (Multi-Select)
            _buildOptionCard(
              context: context,
              icon: Icons.checklist_rounded,
              title: 'اختر من طلابك',
              subtitle: 'حدد عدة طلاب وأضفهم مرة واحدة',
              color: Colors.teal,
              onTap: () {
                Navigator.pop(context);
                _navigateToSelectExisting(context);
              },
            ),
            
            SizedBox(height: context.h(2)),
            
            // Option 1: Add Single Student
            _buildOptionCard(
              context: context,
              icon: Icons.person_add_alt_1,
              title: 'إضافة طالب واحد',
              subtitle: 'أدخل بيانات طالب جديد وأضفه للمجموعة',
              color: Colors.blue,
              onTap: () {
                Navigator.pop(context);
                _navigateToAddSingle(context);
              },
            ),
            
            SizedBox(height: context.h(2)),
            
            // Option 2: Import Excel
            _buildOptionCard(
              context: context,
              icon: Icons.upload_file,
              title: 'استيراد من Excel',
              subtitle: 'رفع ملف Excel يحتوي على عدة طلاب',
              color: Colors.green,
              onTap: () {
                Navigator.pop(context);
                _navigateToImportExcel(context);
              },
            ),
            
            SizedBox(height: context.h(2)),
            
            // Option 3: Transfer from Another Group
            _buildOptionCard(
              context: context,
              icon: Icons.swap_horiz,
              title: 'نقل من مجموعة أخرى',
              subtitle: 'ابحث عن طالب أو امسح QR للنقل',
              color: Colors.purple,
              onTap: () {
                Navigator.pop(context);
                _navigateToTransferStudent(context);
              },
            ),
            
            SizedBox(height: context.h(2)),
            
            // Option 4: Copy Students from Another Group
            _buildOptionCard(
              context: context,
              icon: Icons.copy_all_rounded,
              title: 'نسخ طلاب مجموعة أخرى',
              subtitle: 'إضافة الطلاب لهذه المجموعة مع بقائهم في مجموعتهم',
              color: Colors.orange,
              onTap: () {
                Navigator.pop(context);
                _navigateToCopyFromGroup(context);
              },
            ),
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
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.w(4)),
      child: Container(
        padding: EdgeInsets.all(context.w(5)),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(context.w(4)),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
            width: context.w(0.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(context.w(4)),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(context.w(3)),
              ),
              child: Icon(
                icon,
                color: color,
                size: context.isMobile ? context.icon(8) : context.icon(7),
              ),
            ),
            SizedBox(width: context.w(4)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: context.isMobile ? context.f(4) : context.f(3.8),
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[900],
                    ),
                  ),
                  SizedBox(height: context.h(0.5)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: context.isMobile ? context.f(3.25) : context.f(3),
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: context.isMobile ? context.icon(4.5) : context.icon(4),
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

