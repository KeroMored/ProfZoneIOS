import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/services/student_export_service.dart';
import '../../../groups/data/models/group_model.dart';
import '../../../../config/theme/app_colors.dart';

/// شاشة تحميل بيانات الطلاب
/// تسمح باختيار مجموعات متعددة وتصديرها كـ Excel أو PDF
class DownloadStudentDataScreen extends StatefulWidget {
  final String teacherId;

  const DownloadStudentDataScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<DownloadStudentDataScreen> createState() =>
      _DownloadStudentDataScreenState();
}

class _DownloadStudentDataScreenState extends State<DownloadStudentDataScreen> {
  final Set<String> _selectedGroupIds = {};
  bool _isExporting = false;
  String _exportFormat = 'excel'; // 'excel' or 'pdf'

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('تحميل بيانات الطلاب'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // قسم اختيار نوع التصدير
          _buildExportTypeSelector(),

          const Divider(height: 1),

          // قائمة المجموعات
          Expanded(
            child: _buildGroupsList(),
          ),

          // زر التصدير
          _buildExportButton(),
        ],
      ),
    );
  }

  Widget _buildExportTypeSelector() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'نوع الملف:',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFormatOption(
                  format: 'excel',
                  icon: Icons.table_chart,
                  label: 'Excel',
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFormatOption(
                  format: 'pdf',
                  icon: Icons.picture_as_pdf,
                  label: 'PDF QR Codes',
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormatOption({
    required String format,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    final isSelected = _exportFormat == format;

    return InkWell(
      onTap: () => setState(() => _exportFormat = format),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? color : AppColors.textSecondary,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groups')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('isActive', isEqualTo: true)
          .orderBy('name')
          .limit(50) // ✅ Limit groups list for better performance
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text(
                    'حدث خطأ في تحميل المجموعات',
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          );
        }

        final groups = snapshot.data?.docs ?? [];

        if (groups.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.groups_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد مجموعات',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // زر تحديد الكل / إلغاء تحديد الكل
            Card(
              elevation: 0,
              color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
              child: ListTile(
                leading: Icon(
                  _selectedGroupIds.length == groups.length
                      ? Icons.check_box
                      : Icons.check_box_outline_blank,
                  color: Theme.of(context).primaryColor,
                ),
                title: Text(
                  _selectedGroupIds.length == groups.length
                      ? 'إلغاء تحديد الكل'
                      : 'تحديد الكل',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                onTap: _toggleSelectAll,
              ),
            ),

            const SizedBox(height: 8),

            // المجموعات
            ...groups.map((doc) {
              final group = GroupModel.fromFirestore(doc);
              final isSelected = _selectedGroupIds.contains(group.id);

              return Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected
                        ? Theme.of(context).primaryColor
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: CheckboxListTile(
                  value: isSelected,
                  onChanged: (value) => _toggleGroupSelection(group.id),
                  title: Text(
                    group.name,
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    '${group.studentCount} طالب',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  secondary: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    child: Icon(
                      Icons.groups,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  activeColor: Theme.of(context).primaryColor,
                ),
              );
            }),
          ],
        );
      },
    );
  }

  void _toggleSelectAll() async {
    // جلب عدد المجموعات الحالي
    final groupsSnapshot = await FirebaseFirestore.instance
        .collection('groups')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('isActive', isEqualTo: true)
        .get();

    setState(() {
      if (_selectedGroupIds.length == groupsSnapshot.docs.length) {
        // إلغاء تحديد الكل
        _selectedGroupIds.clear();
      } else {
        // تحديد الكل
        _selectedGroupIds.clear();
        for (final doc in groupsSnapshot.docs) {
          _selectedGroupIds.add(doc.id);
        }
      }
    });
  }

  void _toggleGroupSelection(String groupId) {
    setState(() {
      if (_selectedGroupIds.contains(groupId)) {
        _selectedGroupIds.remove(groupId);
      } else {
        _selectedGroupIds.add(groupId);
      }
    });
  }

  Widget _buildExportButton() {
    final canExport = _selectedGroupIds.isNotEmpty && !_isExporting;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (_selectedGroupIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'تم تحديد ${_selectedGroupIds.length} مجموعة',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: canExport ? _exportData : null,
                icon: _isExporting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(_exportFormat == 'excel'
                        ? Icons.table_chart
                        : Icons.picture_as_pdf),
                label: Text(
                  _isExporting
                      ? 'جاري التصدير...'
                      : _exportFormat == 'excel'
                          ? 'تصدير Excel'
                          : 'تصدير PDF',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: canExport
                      ? (_exportFormat == 'excel' ? Colors.green : Colors.red)
                      : Colors.grey,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportData() async {
    if (_selectedGroupIds.isEmpty || _isExporting) return;

    setState(() => _isExporting = true);

    try {
      // عرض مؤشر التحميل
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                _exportFormat == 'excel'
                    ? 'جاري تصدير البيانات...'
                    : 'جاري إنشاء PDF...',
              ),
            ],
          ),
          duration: const Duration(seconds: 30),
        ),
      );

      // جلب بيانات الطلاب من المجموعات المحددة
      final List<StudentExportData> allStudents = [];
      final Set<String> addedStudentIds = {}; // لتجنب التكرار

      for (final groupId in _selectedGroupIds) {
        // جلب اسم المجموعة
        final groupDoc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .get();

        final groupName = groupDoc.data()?['name'] as String? ?? '';

        // جلب طلاب المجموعة
        final studentsSnapshot = await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .where('teacherId', isEqualTo: widget.teacherId)
            .where('groupId', isEqualTo: groupId)
            .where('isActive', isEqualTo: true)
            .get();

        for (final doc in studentsSnapshot.docs) {
          final data = doc.data();
          final studentId = data['studentId'] as String? ?? '';

          // تجنب إضافة نفس الطالب مرتين إذا كان في مجموعات متعددة
          if (addedStudentIds.contains(studentId)) continue;
          addedStudentIds.add(studentId);

          // جلب معلومات الطالب الكاملة
          String studentCode = '';
          String parentPhone = '';

          try {
            final studentDoc = await FirebaseFirestore.instance
                .collection('students')
                .doc(studentId)
                .get();

            if (studentDoc.exists) {
              final studentData = studentDoc.data()!;
              studentCode = studentData['studentCode'] as String? ?? '';
              parentPhone = studentData['parentPhone'] as String? ?? '';
            }
          } catch (e) {
            print('⚠️ Error fetching student $studentId: $e');
          }

          allStudents.add(StudentExportData(
            studentId: studentId,
            studentName: data['studentName'] as String? ?? '',
            studentCode: studentCode,
            studentPhone: data['studentPhone'] as String? ?? '',
            parentPhone: parentPhone,
            studentGrade: data['studentGrade'] as String? ?? '',
            groupName: groupName,
            totalSessions: data['totalSessions'] as int? ?? 0,
            presentCount: data['presentCount'] as int? ?? 0,
            absentCount: data['absentCount'] as int? ?? 0,
            lateCount: data['lateCount'] as int? ?? 0,
            attendanceRate: (data['attendanceRate'] as num?)?.toDouble() ?? 0.0,
          ));
        }
      }

      if (allStudents.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ لا يوجد طلاب في المجموعات المحددة'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isExporting = false);
        return;
      }

      // تصدير البيانات
      if (_exportFormat == 'excel') {
        await _exportToExcel(allStudents);
      } else {
        await _exportToPDF(allStudents);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ في التصدير: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _exportToExcel(List<StudentExportData> students) async {
    final groupNames = _selectedGroupIds.length == 1
        ? students.first.groupName
        : 'مجموعات_متعددة';

    final file = await StudentExportService.generateStudentsExcel(
      students: students,
      groupName: groupNames,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();

    await StudentExportService.shareFile(
      file,
      subject: 'بيانات الطلاب',
      text: 'ملف Excel يحتوي على بيانات ${students.length} طالب',
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✓ تم تصدير ${students.length} طالب'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _exportToPDF(List<StudentExportData> students) async {
    final groupNames = _selectedGroupIds.length == 1
        ? students.first.groupName
        : 'مجموعات_متعددة';

    final file = await StudentExportService.generateStudentQRCodesPDF(
      students: students,
      groupName: groupNames,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();

    await StudentExportService.shareFile(
      file,
      subject: 'QR Codes الطلاب',
      text: 'ملف PDF يحتوي على QR codes لـ ${students.length} طالب',
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✓ تم إنشاء PDF لـ ${students.length} طالب'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

