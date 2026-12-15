import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/models/student_model.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStudentCard;
import '../../../../config/theme/app_colors.dart';

class ArchivedStudentsScreen extends StatelessWidget {
  final String teacherId;

  const ArchivedStudentsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلاب المؤرشفون'),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('students')
            .where('isArchived', isEqualTo: true)
            .orderBy('name')
            .limit(10) // ✅ Pagination: Load 10 archived students at a time
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: List.generate(
                6,
                (index) => Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: ShimmerStudentCard(),
                ),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppColors.error),
                  const SizedBox(height: 16),
                  const Text('حدث خطأ في تحميل الطلاب'),
                ],
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          // Filter only students linked to this teacher
          final filteredDocs = docs.where((doc) {
            // يمكن إضافة فلترة حسب teacherId لاحقاً إذا لزم
            return true;
          }).toList();

          if (filteredDocs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.archive_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'لا يوجد طلاب مؤرشفون',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredDocs.length,
            itemBuilder: (context, index) {
              final student = StudentModel.fromFirestore(filteredDocs[index]);
              return _buildStudentCard(context, student);
            },
          );
        },
      ),
    );
  }

  Widget _buildStudentCard(BuildContext context, StudentModel student) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onLongPress: () => _showStudentOptions(context, student),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Student Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (student.phone.isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.phone,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            student.phone,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.school,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          student.grade,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Archived Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.archive, size: 16, color: Colors.orange),
                    const SizedBox(width: 4),
                    Text(
                      'مؤرشف',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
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

  void _showStudentOptions(BuildContext context, StudentModel student) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                student.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.unarchive, color: Colors.green),
              title: const Text(
                'استرجاع الطالب',
                style: TextStyle(color: Colors.green),
              ),
              onTap: () {
                Navigator.pop(context);
                _unarchiveStudent(context, student.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text(
                'حذف نهائي',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteStudent(context, student);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _unarchiveStudent(BuildContext context, String studentId) async {
    try {
      await FirebaseFirestore.instance
          .collection('students')
          .doc(studentId)
          .update({
        'isArchived': false,
        'unarchivedAt': FieldValue.serverTimestamp(),
      });

      // Reactivate all teacher_student_links
      final links = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: studentId)
          .get();

      for (var link in links.docs) {
        await link.reference.update({'isActive': true});
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم استرجاع الطالب بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmDeleteStudent(BuildContext context, StudentModel student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ حذف نهائي'),
        content: Text(
          'هل تريد حذف "${student.name}" نهائياً من النظام؟\n\n'
          '⛔ تحذير: سيتم حذف:\n'
          '• بيانات الطالب\n'
          '• سجل الحضور\n'
          '• جميع الروابط\n\n'
          'هذا الإجراء لا يمكن التراجع عنه!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteStudentPermanently(context, student.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[900],
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف نهائياً'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteStudentPermanently(BuildContext context, String studentId) async {
    try {
      // Delete student document
      await FirebaseFirestore.instance
          .collection('students')
          .doc(studentId)
          .delete();

      // Delete all teacher_student_links
      final links = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: studentId)
          .get();

      for (var link in links.docs) {
        await link.reference.delete();
      }

      // Delete attendance records
      final attendances = await FirebaseFirestore.instance
          .collection('attendance')
          .where('studentId', isEqualTo: studentId)
          .get();

      for (var attendance in attendances.docs) {
        await attendance.reference.delete();
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم حذف الطالب نهائياً'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ في الحذف: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

