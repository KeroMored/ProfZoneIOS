import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart'
    show ShimmerStudentCard;
import '../../../../shared/widgets/animations/staggered_animations.dart';
import '../../data/models/student_model.dart';
import 'student_detail_screen.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

/// صف واحد في قايمة الطلاب.
///
/// الطالب ممكن يكون له أكتر من رابط (رابط لكل مجموعة)، فاللي بيتعرض في
/// القايمة هو الطالب مرة واحدة، ومجموعاته كلها متجمّعة في صف واحد.
class StudentRow {
  final String studentId;
  final String name;
  final String phone;
  final String grade;
  final List<String> groups;

  const StudentRow({
    required this.studentId,
    required this.name,
    required this.phone,
    required this.grade,
    required this.groups,
  });

  String get groupsLabel => groups.isEmpty ? '' : groups.join(' · ');

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return name.toLowerCase().contains(q) || phone.contains(query);
  }
}

class TeacherStudentsScreen extends StatefulWidget {
  final String teacherId;

  const TeacherStudentsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<TeacherStudentsScreen> createState() => _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends State<TeacherStudentsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  /// قايمة الروابط صفحة صفحة (20 في المرة) بكورسور.
  static const int _pageSize = 20;

  final List<TeacherStudentLink> _links = [];
  DocumentSnapshot<Map<String, dynamic>>? _lastLinkDoc;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

  /// البحث بيشتغل على كل روابط المدرس، مش على الصفحة اللي اتحملت بس.
  /// أول بحث بيحمّل الباقي مرة واحدة وبعدها بيفلتر محليًا.
  bool _allLinksLoaded = false;
  bool _isLoadingAllForSearch = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  Query<Map<String, dynamic>> _pageQuery() {
    var query = FirebaseFirestore.instance
        .collection('teacher_student_links')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('isActive', isEqualTo: true)
        .limit(_pageSize);
    final last = _lastLinkDoc;
    if (last != null) {
      query = query.startAfterDocument(last);
    }
    return query;
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _lastLinkDoc = null;
      _hasMore = true;
      _allLinksLoaded = false;
      _links.clear();
    });

    try {
      final snapshot = await _pageQuery().get();
      final items = snapshot.docs
          .map((doc) => TeacherStudentLink.fromFirestore(doc))
          .toList();
      if (!mounted) return;
      setState(() {
        _links
          ..clear()
          ..addAll(items);
        _lastLinkDoc = snapshot.docs.isEmpty ? null : snapshot.docs.last;
        _hasMore = snapshot.docs.length == _pageSize;
        _allLinksLoaded = !_hasMore;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore || _lastLinkDoc == null) {
      return;
    }
    setState(() => _isLoadingMore = true);

    try {
      final snapshot = await _pageQuery().get();
      final items = snapshot.docs
          .map((doc) => TeacherStudentLink.fromFirestore(doc))
          .toList();
      if (!mounted) return;
      final seen = _links.map((link) => link.id).toSet();
      setState(() {
        _links.addAll(items.where((link) => !seen.contains(link.id)));
        if (snapshot.docs.isNotEmpty) {
          _lastLinkDoc = snapshot.docs.last;
        }
        _hasMore = snapshot.docs.length == _pageSize;
        _allLinksLoaded = !_hasMore;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('مش قادر أجيب الباقي: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// بتحمّل كل روابط المدرس (بحد أقصى معقول) عشان البحث يلاقي الطالب
  /// حتى لو لسه ما اتحمّلش في القايمة.
  Future<void> _loadAllForSearch() async {
    if (_allLinksLoaded || _isLoadingAllForSearch || !_hasMore) return;
    _isLoadingAllForSearch = true;
    try {
      var guard = 0;
      while (_hasMore && guard < 40) {
        guard++;
        await _loadMore();
        if (!mounted) return;
      }
      _allLinksLoaded = true;
    } finally {
      _isLoadingAllForSearch = false;
    }
  }

  /// بتحوّل الروابط لصفوف طلاب: طالب واحد لكل studentId، والمجموعات
  /// المتكررة بتتجمّع، والروابط اللي من غير مجموعة مش بتعمل صف زيادة.
  List<StudentRow> _rows() {
    final byStudent = <String, StudentRow>{};
    for (final link in _links) {
      if (!link.isActive) continue;
      final existing = byStudent[link.studentId];
      final groupName = link.groupName.trim();
      if (existing == null) {
        byStudent[link.studentId] = StudentRow(
          studentId: link.studentId,
          name: link.studentName,
          phone: link.studentPhone,
          grade: link.studentGrade,
          groups: groupName.isEmpty ? const [] : [groupName],
        );
      } else if (groupName.isNotEmpty && !existing.groups.contains(groupName)) {
        byStudent[link.studentId] = StudentRow(
          studentId: existing.studentId,
          name: existing.name,
          phone: existing.phone,
          grade: existing.grade,
          groups: [...existing.groups, groupName],
        );
      }
    }
    final rows = byStudent.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return rows;
  }

  List<StudentRow> _visibleRows() {
    final rows = _rows();
    if (_searchQuery.isEmpty) return rows;
    return rows.where((row) => row.matches(_searchQuery)).toList();
  }

  void _performSearch() {
    final query = _searchController.text.trim();
    setState(() => _searchQuery = query);
    // البحث لازم يشوف كل الطلاب، مش أول صفحة بس. التحميل في الخلفية
    // والقايمة بتتفلتر أول ما الصفحات توصل.
    if (query.isNotEmpty) {
      _loadAllForSearch();
    }
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.w(4),
            context.h(1.2),
            context.w(4),
            context.h(0.8),
          ),
          child: TeacherSearchBar(
            controller: _searchController,
            onSearch: _performSearch,
            onClear: _clearSearch,
            showClear: _searchQuery.isNotEmpty,
          ),
        ),
        if (_summaryLine != null)
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.w(5),
              context.h(0.4),
              context.w(5),
              context.h(0.8),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                _summaryLine!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ),
          ),
        Expanded(child: _buildStudentsList(context)),
      ],
    );
  }

  /// سطر صغير تحت البحث: كام طالب وكام مجموعة. بيختفي وقت البحث عشان
  /// الأرقام تفضل حقيقية مش أرقام نتيجة البحث.
  String? get _summaryLine {
    if (_isLoading || _error != null || _searchQuery.isNotEmpty) return null;
    final rows = _rows();
    if (rows.isEmpty) return null;
    final groups = <String>{for (final row in rows) ...row.groups};
    if (groups.isEmpty) return TeacherFormat.students(rows.length);
    return '${TeacherFormat.students(rows.length)} · ${TeacherFormat.groups(groups.length)}';
  }

  Widget _buildStudentsList(BuildContext context) {
    if (_error != null) {
      return _buildErrorState(_error!);
    }

    if (_isLoading) {
      return ListView(
        padding: EdgeInsets.all(context.w(4)),
        children: List.generate(
          6,
          (index) => Padding(
            padding: EdgeInsets.only(bottom: context.h(1.5)),
            child: ShimmerStudentCard(),
          ),
        ),
      );
    }

    if (_links.isEmpty) {
      return _buildEmptyState();
    }

    final visible = _visibleRows();
    if (visible.isEmpty) {
      // لو لسه بنحمّل باقي الطلاب عشان البحث، منقولش «مفيش نتائج» بدرى.
      if (_searchQuery.isNotEmpty && !_allLinksLoaded) {
        return const Center(child: CircularProgressIndicator());
      }
      return _buildNoResultsState();
    }

    // مؤشر التحميل بيظهر بس واحنا مش بنبحث. وقت البحث النتايج بتظهر
    // من غير ما يفضل مؤشر بيلف تحتها.
    final showLoadMoreSpinner = _hasMore && _searchQuery.isEmpty;

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: visible.length + (showLoadMoreSpinner ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= visible.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          return StaggeredListAnimation(
            index: index,
            child: _buildStudentCard(visible[index]),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return TeacherEmptyState(
      icon: Icons.people_alt_rounded,
      title: 'لا يوجد طلاب بعد',
      subtitle: 'استخدم زر + بالأسفل لإضافة أول طالب',
    );
  }

  Widget _buildNoResultsState() {
    return TeacherEmptyState(
      icon: Icons.search_off_rounded,
      title: 'لا توجد نتائج',
      subtitle: 'حاول البحث باسم أو رقم تليفون تاني',
      tone: TeacherTone.neutral,
    );
  }

  Widget _buildErrorState(String error) {
    return TeacherEmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'مش قادر أجيب الطلاب',
      subtitle: error,
      tone: TeacherTone.danger,
      action: TeacherButton(
        label: 'إعادة المحاولة',
        icon: Icons.refresh_rounded,
        expanded: false,
        onPressed: _loadFirstPage,
      ),
    );
  }

  Widget _buildStudentCard(StudentRow row) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.1)),
      child: TeacherStudentCard(
        name: row.name,
        phone: row.phone,
        group: row.groupsLabel,
        grade: row.grade,
        onTap: () => _viewStudentDetails(row),
        onLongPress: () => _confirmRemove(row),
      ),
    );
  }

  void _viewStudentDetails(StudentRow row) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentDetailScreen(
          studentId: row.studentId,
          teacherId: widget.teacherId,
        ),
      ),
    ).then((_) {
      if (mounted) _loadFirstPage();
    });
  }

  /// شيل الطالب من قايمة المدرس ده بس: بنوقف روابطه مع المدرس ده،
  /// ومش بنلمس مستند الطالب ولا مستند المستخدم ولا روابط أي مدرس تاني.
  Future<void> _confirmRemove(StudentRow row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('شيل الطالب من قايمتك'),
        content: Text(
          'هيتشال ${row.name} من قايمتك انت بس، ومش هيظهر عندك تاني.\n\n'
          'بياناته في المدرسة ومجموعاته عند أي مدرس تاني مش هتتأثر.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'شيله من قايمتي',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final linksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('studentId', isEqualTo: row.studentId)
          .get();

      final groupIds = <String>{};
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in linksSnapshot.docs) {
        if ((doc.data()['isActive'] as bool? ?? true) == false) continue;
        batch.update(doc.reference, {
          'isActive': false,
          'unlinkedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final groupId = (doc.data()['groupId'] as String?) ?? '';
        if (groupId.isNotEmpty) groupIds.add(groupId);
      }
      await batch.commit();

      // نعدّل عدّاد الطلاب في المجموعات اللي كان فيها
      for (final groupId in groupIds) {
        try {
          await FirebaseFirestore.instance
              .collection('groups')
              .doc(groupId)
              .update({'studentCount': FieldValue.increment(-1)});
        } catch (_) {
          // المجموعة ممكن تكون اتشالت — مش مشكلة
        }
      }

      if (!mounted) return;
      setState(() {
        _links.removeWhere((link) => link.studentId == row.studentId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم شيل ${row.name} من قايمتك'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('مش قادر أشيل الطالب: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
