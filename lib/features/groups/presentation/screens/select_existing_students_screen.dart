import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../students/data/models/student_model.dart';

class SelectExistingStudentsScreen extends StatefulWidget {
  final String teacherId;
  final String groupId;
  final String groupName;

  const SelectExistingStudentsScreen({
    super.key,
    required this.teacherId,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<SelectExistingStudentsScreen> createState() =>
      _SelectExistingStudentsScreenState();
}

class _SelectExistingStudentsScreenState
    extends State<SelectExistingStudentsScreen> {
  final ScrollController _scrollController = ScrollController();
  final Set<String> _selectedStudentIds = {};
  final List<StudentModel> _students = [];
  final Set<String> _existingStudentIds = {};
  final Set<String> _allTeacherStudentIds = {}; // All teacher's student IDs
  
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  DocumentSnapshot? _lastDocument;
  String? _error;
  bool _isAddingStudents = false;

  static const int _pageSize = 15; // ✅ Pagination: 15 students per page

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadExistingStudents();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore) {
        _loadMore();
      }
    }
  }

  // ✅ Step 1: Load existing students in the group + Get all teacher's student IDs
  Future<void> _loadExistingStudents() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Get students already in this group
      final linksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.groupId)
          .get();

      _existingStudentIds.clear();
      for (var doc in linksSnapshot.docs) {
        final studentId = doc.data()['studentId'] as String?;
        if (studentId != null) {
          _existingStudentIds.add(studentId);
        }
      }

      // ✅ Get ALL teacher's student IDs (from any group) for filtering
      final allLinksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .get();

      _allTeacherStudentIds.clear();
      for (var doc in allLinksSnapshot.docs) {
        final studentId = doc.data()['studentId'] as String?;
        if (studentId != null) {
          _allTeacherStudentIds.add(studentId);
        }
      }

      // Now load first page of students
      await _loadStudents();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'حدث خطأ في تحميل البيانات';
          _isLoading = false;
        });
      }
    }
  }

  // ✅ Load available students with proper pagination
  Future<void> _loadStudents() async {
    if (_isLoading && _students.isNotEmpty) return;

    try {
      setState(() {
        if (_students.isEmpty) {
          _isLoading = true;
        }
        _error = null;
      });

      // ✅ Query students collection with pagination
      Query query = FirebaseFirestore.instance
          .collection('students')
          .orderBy('name')
          .limit(_pageSize);

      // Add startAfter for pagination
      if (_lastDocument != null) {
        query = query.startAfterDocument(_lastDocument!);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        setState(() {
          _hasMore = false;
          _isLoading = false;
        });
        return;
      }

      // Filter students: must be teacher's student AND not in current group
      for (var doc in snapshot.docs) {
        if (!doc.exists) continue;
        
        final studentId = doc.id;
        
        // ✅ Check if this student belongs to teacher AND not in current group
        if (_allTeacherStudentIds.contains(studentId) && 
            !_existingStudentIds.contains(studentId)) {
          try {
            final student = StudentModel.fromFirestore(doc);
            // Check for duplicates before adding
            if (!_students.any((s) => s.id == student.id)) {
              _students.add(student);
            }
          } catch (e) {
            print('Error parsing student ${doc.id}: $e');
          }
        }
      }

      setState(() {
        _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
        _hasMore = snapshot.docs.length == _pageSize;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'حدث خطأ في تحميل الطلاب';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore || _lastDocument == null) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      // ✅ Query next page
      final query = FirebaseFirestore.instance
          .collection('students')
          .orderBy('name')
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        setState(() {
          _hasMore = false;
          _isLoadingMore = false;
        });
        return;
      }

      // Filter students
      for (var doc in snapshot.docs) {
        if (!doc.exists) continue;
        
        final studentId = doc.id;
        
        if (_allTeacherStudentIds.contains(studentId) && 
            !_existingStudentIds.contains(studentId)) {
          try {
            final student = StudentModel.fromFirestore(doc);
            if (!_students.any((s) => s.id == student.id)) {
              _students.add(student);
            }
          } catch (e) {
            print('Error parsing student ${doc.id}: $e');
          }
        }
      }

      setState(() {
        _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
        _hasMore = snapshot.docs.length == _pageSize;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  void _toggleStudent(String studentId) {
    setState(() {
      if (_selectedStudentIds.contains(studentId)) {
        _selectedStudentIds.remove(studentId);
      } else {
        _selectedStudentIds.add(studentId);
      }
    });
  }

  // ✅ Add selected students to group
  Future<void> _addStudentsToGroup() async {
    if (_selectedStudentIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ اختر طالب واحد على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isAddingStudents = true;
    });

    try {
      final batch = FirebaseFirestore.instance.batch();
      int addedCount = 0;

      for (final studentId in _selectedStudentIds) {
        final student = _students.firstWhere((s) => s.id == studentId);

        // Create new link for this group
        final linkRef = FirebaseFirestore.instance
            .collection('teacher_student_links')
            .doc();

        batch.set(linkRef, {
          'teacherId': widget.teacherId,
          'studentId': studentId,
          'studentName': student.name,
          'studentPhone': student.phone,
          'studentCode': student.studentCode,
          'parentPhone': student.parentPhone,
          'studentGrade': student.grade,
          'groupId': widget.groupId,
          'groupName': widget.groupName,
          'isActive': true,
          'totalSessions': 0,
          'presentCount': 0,
          'absentCount': 0,
          'lateCount': 0,
          'attendanceRate': 0.0,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        addedCount++;
      }

      // 🔥 المهم: نزود عدد الطلاب في المجموعة
      final groupRef = FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId);
      
      batch.update(groupRef, {
        'studentCount': FieldValue.increment(_selectedStudentIds.length),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mounted) {
        Navigator.pop(context, addedCount);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ تم إضافة $addedCount طالب للمجموعة'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAddingStudents = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ حدث خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: context.isMobile ? context.h(7) : context.h(6),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'اختر من طلابك',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontSize: context.isMobile ? context.f(4.5) : context.f(4),
              ),
            ),
            Text(
              widget.groupName,
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3) : context.f(2.5),
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          if (_selectedStudentIds.isNotEmpty)
            Center(
              child: Container(
                margin: EdgeInsets.only(right: context.w(4)),
                padding: EdgeInsets.symmetric(
                  horizontal: context.w(3),
                  vertical: context.h(0.5),
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(context.w(5)),
                ),
                child: Text(
                  '${_selectedStudentIds.length}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _selectedStudentIds.isNotEmpty
          ? SafeArea(
              child: Container(
                padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isAddingStudents ? null : _addStudentsToGroup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(
                      vertical: context.isMobile ? context.h(2) : context.h(1.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        context.isMobile ? context.w(3) : context.w(2.5),
                      ),
                    ),
                  ),
                  child: _isAddingStudents
                      ? SizedBox(
                          height: context.h(3),
                          width: context.h(3),
                          child: const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'إضافة ${_selectedStudentIds.length} طالب',
                          style: TextStyle(
                            fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_isLoading && _students.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: context.isMobile ? context.icon(16) : context.icon(14),
              color: Colors.red[300],
            ),
            SizedBox(height: context.h(2)),
            Text(
              _error!,
              style: TextStyle(
                fontSize: context.isMobile ? context.f(4) : context.f(3.5),
              ),
            ),
            SizedBox(height: context.h(2)),
            ElevatedButton(
              onPressed: _loadExistingStudents,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    if (_students.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: context.isMobile ? context.icon(20) : context.icon(16),
              color: Colors.grey[400],
            ),
            SizedBox(height: context.h(2)),
            Text(
              'جميع طلابك موجودون في المجموعة',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: context.h(1)),
            Text(
              'أو ليس لديك طلاب بعد',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
      itemCount: _students.length + ((_isLoadingMore || _hasMore) ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _students.length) {
          // Show loading indicator when loading more
          if (_isLoadingMore) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(context.h(2)),
                child: const CircularProgressIndicator(),
              ),
            );
          }
          // Placeholder to trigger load more
          return const SizedBox(height: 1);
        }

        final student = _students[index];
        final isSelected = _selectedStudentIds.contains(student.id);

        return _buildStudentCard(student, isSelected);
      },
    );
  }

  Widget _buildStudentCard(StudentModel student, bool isSelected) {
    return Container(
      margin: EdgeInsets.only(bottom: context.h(1.5)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          context.isMobile ? context.w(4) : context.w(3),
        ),
        border: Border.all(
          color: isSelected
              ? AppColors.primary
              : Colors.grey.shade200,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _toggleStudent(student.id),
          borderRadius: BorderRadius.circular(
            context.isMobile ? context.w(4) : context.w(3),
          ),
          child: Padding(
            padding: EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
            child: Row(
              children: [
                // Checkbox
                Container(
                  width: context.isMobile ? context.w(6) : context.w(5),
                  height: context.isMobile ? context.w(6) : context.w(5),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.grey[400]!,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(context.w(1.5)),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check,
                          size: context.isMobile ? context.icon(4) : context.icon(3.5),
                          color: Colors.white,
                        )
                      : null,
                ),
                SizedBox(width: context.w(3)),

                // Avatar
                Container(
                  width: context.isMobile ? context.w(12) : context.w(10),
                  height: context.isMobile ? context.w(12) : context.w(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withValues(alpha: 0.7),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      student.name.isNotEmpty ? student.name[0].toUpperCase() : '؟',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.isMobile ? context.f(5) : context.f(4.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: context.w(3)),

                // Student info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        style: TextStyle(
                          fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: context.h(0.5)),
                      Row(
                        children: [
                          Icon(
                            Icons.phone,
                            size: context.isMobile ? context.icon(3.5) : context.icon(3),
                            color: Colors.grey[600],
                          ),
                          SizedBox(width: context.w(1)),
                          Text(
                            student.parentPhone,
                            style: TextStyle(
                              fontSize: context.isMobile ? context.f(3) : context.f(2.5),
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      if (student.grade.isNotEmpty) ...[
                        SizedBox(height: context.h(0.5)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.w(2),
                            vertical: context.h(0.3),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(context.w(1)),
                          ),
                          child: Text(
                            student.grade,
                            style: TextStyle(
                              fontSize: context.isMobile ? context.f(2.5) : context.f(2),
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
