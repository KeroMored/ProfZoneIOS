import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

class CopyStudentsFromGroupScreen extends StatefulWidget {
  final String targetGroupId;
  final String targetGroupName;
  final String teacherId;

  const CopyStudentsFromGroupScreen({
    super.key,
    required this.targetGroupId,
    required this.targetGroupName,
    required this.teacherId,
  });

  @override
  State<CopyStudentsFromGroupScreen> createState() =>
      _CopyStudentsFromGroupScreenState();
}

class _CopyStudentsFromGroupScreenState
    extends State<CopyStudentsFromGroupScreen> {
  String? _selectedGroupId;
  String? _selectedGroupName;
  final Set<String> _selectedStudents = {};
  bool _isLoading = false;

  /// كاش بيانات الطلاب: _loadStudentsData بتعمل قراية لكل طالب، وكانت
  /// بتتنادى من جوه build فبتعيد القراءة كل مرة الشاشة بتتبني. دلوقتي
  /// بتتحسب مرة واحدة لكل مجموعة، وبتتصلح لما عدد الطلاب يتغير.
  Future<List<Map<String, dynamic>>>? _studentsFuture;
  String? _studentsFutureKey;

  Future<List<Map<String, dynamic>>> _studentsFor(
    List<QueryDocumentSnapshot> linkDocs,
  ) {
    final key = '${_selectedGroupId ?? ''}:${linkDocs.length}';
    if (_studentsFuture == null || _studentsFutureKey != key) {
      _studentsFutureKey = key;
      _studentsFuture = _loadStudentsData(linkDocs);
    }
    return _studentsFuture!;
  }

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
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'نسخ طلاب من مجموعة',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'إلى: ${widget.targetGroupName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
      ),
      body: Column(
        children: [
          // Info Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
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
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'الطلاب المنسوخون سينتمون للمجموعتين معاً',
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
          ),

          // Groups List
          Expanded(
            child: _selectedGroupId == null
                ? _buildGroupsList()
                : _buildStudentsList(),
          ),
        ],
      ),
      floatingActionButton: _selectedStudents.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _isLoading ? null : _copySelectedStudents,
              backgroundColor: AppColors.primary,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.copy_all),
              label: Text(
                _isLoading
                    ? 'جاري النسخ...'
                    : 'نسخ ${_selectedStudents.length} طالب',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );
  }

  Widget _buildGroupsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groups')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('isArchived', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(50) // المدرس مش بيعمل 50 مجموعة، والحد بيمنع قراءة الكل
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState('خطأ في تحميل المجموعات');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.folder_off,
            title: 'لا توجد مجموعات أخرى',
            subtitle: 'قم بإنشاء مجموعات أخرى أولاً',
          );
        }

        final groups = snapshot.data!.docs
            .where((doc) => doc.id != widget.targetGroupId)
            .toList();

        if (groups.isEmpty) {
          return _buildEmptyState(
            icon: Icons.folder_off,
            title: 'لا توجد مجموعات أخرى',
            subtitle: 'قم بإنشاء مجموعات أخرى أولاً',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final doc = groups[index];
            final data = doc.data() as Map<String, dynamic>;
            final groupName = data['name'] as String;
            final grade = data['grade'] as String? ?? '';
            final studentCount = data['studentCount'] as int? ?? 0;

            return _buildGroupCard(
              groupId: doc.id,
              groupName: groupName,
              grade: grade,
              studentCount: studentCount,
            );
          },
        );
      },
    );
  }

  Widget _buildGroupCard({
    required String groupId,
    required String groupName,
    required String grade,
    required int studentCount,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedGroupId = groupId;
              _selectedGroupName = groupName;
            });
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFec8345).withValues(alpha: 0.2),
                        const Color(0xFFec8345).withValues(alpha: 0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.folder,
                    color: Color(0xFFec8345),
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      if (grade.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          grade,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.people,
                            size: 16,
                            color: Colors.grey[500],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$studentCount طالب',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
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
        ),
      ),
    );
  }

  Widget _buildStudentsList() {
    return Column(
      children: [
        // Back to groups button
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: TeacherButton(
            label: 'رجوع للمجموعات | ${_selectedGroupName ?? ''}',
            icon: Icons.arrow_back_rounded,
            style: TeacherButtonStyle.tonal,
            onPressed: () {
              setState(() {
                _selectedGroupId = null;
                _selectedGroupName = null;
                _selectedStudents.clear();
              });
            },
          ),
        ),
        const SizedBox(height: 12),

        // Select All / Deselect All button
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('teacher_student_links')
              .where('teacherId', isEqualTo: widget.teacherId)
              .where('groupId', isEqualTo: _selectedGroupId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const SizedBox.shrink();
            }

            return FutureBuilder<List<Map<String, dynamic>>>(
              future: _studentsFor(snapshot.data!.docs),
              builder: (context, studentsSnapshot) {
                if (!studentsSnapshot.hasData) {
                  return const SizedBox.shrink();
                }

                final students = studentsSnapshot.data!;
                final allStudentIds = students.map((s) => s['id'] as String).toList();
                final allSelected = students.isNotEmpty && 
                    allStudentIds.every((id) => _selectedStudents.contains(id));

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: TeacherButton(
                    label: allSelected
                        ? 'إلغاء تحديد الكل'
                        : 'تحديد الكل (${students.length})',
                    icon: allSelected
                        ? Icons.check_box_outlined
                        : Icons.check_box_rounded,
                    style: allSelected
                        ? TeacherButtonStyle.ghost
                        : TeacherButtonStyle.tonal,
                    onPressed: () {
                      setState(() {
                        if (allSelected) {
                          _selectedStudents.clear();
                        } else {
                          _selectedStudents.addAll(allStudentIds);
                        }
                      });
                    },
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 16),

        // Students list
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('teacher_student_links')
                .where('teacherId', isEqualTo: widget.teacherId)
                .where('groupId', isEqualTo: _selectedGroupId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildErrorState('خطأ في تحميل الطلاب');
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return _buildEmptyState(
                  icon: Icons.people_outline,
                  title: 'لا يوجد طلاب',
                  subtitle: 'هذه المجموعة فارغة',
                );
              }

              return FutureBuilder<List<Map<String, dynamic>>>(
                future: _studentsFor(snapshot.data!.docs),
                builder: (context, studentsSnapshot) {
                  if (!studentsSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final students = studentsSnapshot.data!;

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students[index];
                      return _buildStudentCard(student);
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// بتجيب بيانات الطلاب باستعلام واحد لكل 30 معرّف، بدل قراءة مستند لكل
  /// طالب في لوب (قراءة لكل طالب ورحلة سيرفر لكل واحد).
  Future<List<Map<String, dynamic>>> _loadStudentsData(
      List<QueryDocumentSnapshot> linkDocs) async {
    if (linkDocs.isEmpty) return const [];

    final linkIdByStudent = <String, String>{};
    for (final linkDoc in linkDocs) {
      final linkData = linkDoc.data() as Map<String, dynamic>;
      final studentId = linkData['studentId'] as String?;
      if (studentId == null || studentId.isEmpty) continue;
      linkIdByStudent[studentId] = linkDoc.id;
    }

    final studentIds = linkIdByStudent.keys.toList();
    if (studentIds.isEmpty) return const [];

    final students = <Map<String, dynamic>>[];

    // فايربيز بيقبل 30 معرّف في whereIn، فبنقسّم على دفعات
    for (var i = 0; i < studentIds.length; i += 30) {
      final chunk = studentIds.skip(i).take(30).toList();
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('students')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();

        for (final studentDoc in snapshot.docs) {
          final studentData = studentDoc.data();
          students.add({
            'id': studentDoc.id,
            'linkId': linkIdByStudent[studentDoc.id] ?? '',
            'name': studentData['name'] ?? 'غير معروف',
            'studentCode': studentData['studentCode'] ?? '',
            'grade': studentData['grade'] ?? '',
            'phone': studentData['phone'] ?? '',
          });
        }
      } catch (e) {
        debugPrint('Error loading students batch $i: $e');
      }
    }

    // نفس ترتيب الروابط اللي جاي من الاستعلام
    final order = {
      for (var i = 0; i < studentIds.length; i++) studentIds[i]: i,
    };
    students.sort((a, b) =>
        (order[a['id']] ?? 0).compareTo(order[b['id']] ?? 0));

    return students;
  }

  Widget _buildStudentCard(Map<String, dynamic> student) {
    final studentId = student['id'] as String;
    final isSelected = _selectedStudents.contains(studentId);
    final name = (student['studentName'] ?? student['name'] ?? 'غير معروف') as String;
    final phone = (student['studentPhone'] ?? student['phone'] ?? '') as String;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TeacherStudentCard(
        name: name,
        phone: phone,
        grade: student['grade'] as String?,
        onTap: () {
          setState(() {
            if (isSelected) {
              _selectedStudents.remove(studentId);
            } else {
              _selectedStudents.add(studentId);
            }
          });
        },
        trailing: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.secondary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isSelected
                  ? AppColors.secondary
                  : AppColors.border,
              width: 1.6,
            ),
          ),
          child: isSelected
              ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
              : null,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 16, color: Colors.red),
          ),
        ],
      ),
    );
  }

  Future<void> _copySelectedStudents() async {
    setState(() => _isLoading = true);

    try {
      int successCount = 0;

      for (final studentId in _selectedStudents) {
        try {
          // Check if student already exists in target group
          final existingLink = await FirebaseFirestore.instance
              .collection('teacher_student_links')
              .where('teacherId', isEqualTo: widget.teacherId)
              .where('studentId', isEqualTo: studentId)
              .where('groupId', isEqualTo: widget.targetGroupId)
              .get();

          if (existingLink.docs.isNotEmpty) {
            // Student already in target group, skip
            continue;
          }

          // Get student data
          final studentDoc = await FirebaseFirestore.instance
              .collection('students')
              .doc(studentId)
              .get();

          if (!studentDoc.exists) continue;

          final studentData = studentDoc.data()!;

          // Create new link for target group
          await FirebaseFirestore.instance
              .collection('teacher_student_links')
              .add({
            'teacherId': widget.teacherId,
            'studentId': studentId,
            'studentName': studentData['name'] ?? 'غير معروف',
            'groupId': widget.targetGroupId,
            'groupName': widget.targetGroupName,
            'grade': studentData['grade'] ?? '',
            'isActive': true,
            'createdAt': FieldValue.serverTimestamp(),
          });

          // Increment student count in target group
          await FirebaseFirestore.instance
              .collection('groups')
              .doc(widget.targetGroupId)
              .update({
            'studentCount': FieldValue.increment(1),
          });

          successCount++;
        } catch (e) {
          debugPrint('Error copying student $studentId: $e');
        }
      }

      if (!mounted) return;

      setState(() => _isLoading = false);

      Navigator.pop(context, successCount);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            successCount > 0
                ? '✅ تم نسخ $successCount طالب بنجاح'
                : '❌ لم يتم نسخ أي طالب',
          ),
          backgroundColor: successCount > 0 ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

