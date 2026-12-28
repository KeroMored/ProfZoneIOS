import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../config/theme/app_colors.dart';

/// طالب متاح للإضافة للمجموعة.
///
/// البيانات بتتجاب من teacher_student_links نفسه (الرابط فيه اسم الطالب
/// وتليفونه وكوده)، فمفيش قراءة زيادة من collection الطلاب كلها.
class _AvailableStudent {
  final String id;
  final String name;
  final String phone;
  final String parentPhone;
  final String studentCode;
  final String grade;

  const _AvailableStudent({
    required this.id,
    required this.name,
    required this.phone,
    required this.parentPhone,
    required this.studentCode,
    required this.grade,
  });
}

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
  final TextEditingController _searchController = TextEditingController();

  final Set<String> _selectedStudentIds = <String>{};

  /// كل طلاب المدرس اللي مش في المجموعة دي (من أي مجموعة تانية أو بدون مجموعة)
  final List<_AvailableStudent> _allStudents = <_AvailableStudent>[];

  /// اللي معروض فعلاً بعد البحث
  List<_AvailableStudent> _visibleStudents = <_AvailableStudent>[];

  String _searchQuery = '';
  bool _isLoading = false;
  bool _isAddingStudents = false;
  String? _error;

  static const int _pageSize = 30;
  int _visibleCount = _pageSize;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadAvailableStudents();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (_visibleCount < _visibleStudents.length) {
        setState(() {
          _visibleCount = (_visibleCount + _pageSize)
              .clamp(0, _visibleStudents.length)
              .toInt();
        });
      }
    }
  }

  /// كل طلاب المدرس، ناقص اللي متضافين بالفعل للمجموعة دي.
  ///
  /// قبل كده كان بيقرا أول 15 طالب من collection الطلاب كلها ويفلترهم بعد
  /// كده، فكانت القايمة بتطلع طالب واحد أو فاضية. دلوقتي المصدر هو روابط
  /// المدرس نفسه، فاللي بيظهر هو كل طلابه فعلاً.
  Future<void> _loadAvailableStudents() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // 1) طلاب المجموعة دي
      final groupLinks = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.groupId)
          .get();

      final existingIds = <String>{};
      for (final doc in groupLinks.docs) {
        final id = doc.data()['studentId'] as String?;
        if (id != null && id.isNotEmpty) existingIds.add(id);
      }

      // 2) كل روابط المدرس
      final allLinks = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .get();

      final byId = <String, _AvailableStudent>{};
      for (final doc in allLinks.docs) {
        final data = doc.data();
        final id = data['studentId'] as String?;
        if (id == null || id.isEmpty) continue;
        if (existingIds.contains(id)) continue;
        if (byId.containsKey(id)) continue;

        final code = (data['studentCode'] as String?) ?? id;
        final rawName = (data['studentName'] as String?)?.trim() ?? '';

        byId[id] = _AvailableStudent(
          id: id,
          name: rawName.isEmpty ? 'طالب $code' : rawName,
          phone: (data['studentPhone'] as String?) ?? '',
          parentPhone: (data['parentPhone'] as String?) ?? '',
          studentCode: code,
          grade: (data['studentGrade'] as String?) ?? '',
        );
      }

      final students = byId.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      if (!mounted) return;
      setState(() {
        _allStudents
          ..clear()
          ..addAll(students);
        _applyFilter();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'حدث خطأ في تحميل الطلاب';
        _isLoading = false;
      });
    }
  }

  void _applyFilter() {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      _visibleStudents = List<_AvailableStudent>.of(_allStudents);
    } else {
      _visibleStudents = _allStudents.where((student) {
        return student.name.toLowerCase().contains(query) ||
            student.phone.contains(query) ||
            student.parentPhone.contains(query) ||
            student.studentCode.contains(query);
      }).toList();
    }
    _visibleCount = _pageSize;
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
      _applyFilter();
    });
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
        final index = _allStudents.indexWhere((s) => s.id == studentId);
        if (index == -1) continue;
        final student = _allStudents[index];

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

      if (addedCount == 0) {
        setState(() => _isAddingStudents = false);
        return;
      }

      // 🔥 المهم: نزود عدد الطلاب في المجموعة
      final groupRef = FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId);

      batch.update(groupRef, {
        'studentCount': FieldValue.increment(addedCount),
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
                padding: EdgeInsets.all(
                    context.isMobile ? context.w(4) : context.w(3)),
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
                      vertical:
                          context.isMobile ? context.h(2) : context.h(1.5),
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
                            fontSize: context.isMobile
                                ? context.f(4)
                                : context.f(3.5),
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
    if (_isLoading && _allStudents.isEmpty) {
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
              onPressed: _loadAvailableStudents,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    if (_allStudents.isEmpty) {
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

    final shown = _visibleCount < _visibleStudents.length
        ? _visibleCount
        : _visibleStudents.length;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.isMobile ? context.w(4) : context.w(3),
            context.h(1.5),
            context.isMobile ? context.w(4) : context.w(3),
            context.h(1),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم أو التليفون أو الكود',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(
                horizontal: context.w(4),
                vertical: context.h(1.5),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(context.w(3)),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(context.w(3)),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.isMobile ? context.w(4) : context.w(3),
          ),
          child: Row(
            children: [
              Text(
                '${_visibleStudents.length} طالب متاح للإضافة',
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(3.2) : context.f(2.8),
                  color: Colors.grey[600],
                ),
              ),
              const Spacer(),
              if (_selectedStudentIds.isNotEmpty)
                TextButton(
                  onPressed: () {
                    setState(() => _selectedStudentIds.clear());
                  },
                  child: Text(
                    'إلغاء الاختيار',
                    style: TextStyle(
                      fontSize:
                          context.isMobile ? context.f(3.2) : context.f(2.8),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _visibleStudents.isEmpty
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(context.w(6)),
                    child: Text(
                      'مفيش طالب بالاسم ده',
                      style: TextStyle(
                        fontSize:
                            context.isMobile ? context.f(3.5) : context.f(3),
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.all(
                    context.isMobile ? context.w(4) : context.w(3),
                  ),
                  itemCount: shown,
                  itemBuilder: (context, index) {
                    final student = _visibleStudents[index];
                    final isSelected =
                        _selectedStudentIds.contains(student.id);
                    return _buildStudentCard(student, isSelected);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStudentCard(_AvailableStudent student, bool isSelected) {
    return Container(
      margin: EdgeInsets.only(bottom: context.h(1.5)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          context.isMobile ? context.w(4) : context.w(3),
        ),
        border: Border.all(
          color: isSelected ? AppColors.primary : Colors.grey.shade200,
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
            padding:
                EdgeInsets.all(context.isMobile ? context.w(4) : context.w(3)),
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
                          size: context.isMobile
                              ? context.icon(4)
                              : context.icon(3.5),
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
                      student.name.isNotEmpty
                          ? student.name[0].toUpperCase()
                          : '؟',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize:
                            context.isMobile ? context.f(5) : context.f(4.5),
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
                          fontSize:
                              context.isMobile ? context.f(4) : context.f(3.5),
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
                            size: context.isMobile
                                ? context.icon(3.5)
                                : context.icon(3),
                            color: Colors.grey[600],
                          ),
                          SizedBox(width: context.w(1)),
                          Text(
                            student.parentPhone.isNotEmpty
                                ? student.parentPhone
                                : student.phone,
                            style: TextStyle(
                              fontSize: context.isMobile
                                  ? context.f(3)
                                  : context.f(2.5),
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
                              fontSize: context.isMobile
                                  ? context.f(2.5)
                                  : context.f(2),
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
