import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStudentCard;
import '../../../../shared/widgets/animations/staggered_animations.dart';
import '../../data/models/student_model.dart';
import 'student_detail_screen.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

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

  /// قايمة الطلاب بقت صفحة صفحة (20 في المرة) بكورسور، بدل listener على كل
  /// روابط المدرس. التحديث بزرار أو بسحب القايمة.
  static const int _pageSize = 20;

  final List<TeacherStudentLink> _links = [];
  DocumentSnapshot<Map<String, dynamic>>? _lastLinkDoc;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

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
    });

    try {
      final snapshot = await _pageQuery().get();
      final items = snapshot.docs
          .map((doc) => TeacherStudentLink.fromFirestore(doc))
          .toList()
        ..sort((a, b) => a.studentName.compareTo(b.studentName));
      if (!mounted) return;
      setState(() {
        _links
          ..clear()
          ..addAll(items);
        _lastLinkDoc = snapshot.docs.isEmpty ? null : snapshot.docs.last;
        _hasMore = snapshot.docs.length == _pageSize;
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
          .toList()
        ..sort((a, b) => a.studentName.compareTo(b.studentName));
      if (!mounted) return;
      final seen = _links.map((link) => link.id).toSet();
      setState(() {
        _links.addAll(items.where((link) => !seen.contains(link.id)));
        if (snapshot.docs.isNotEmpty) {
          _lastLinkDoc = snapshot.docs.last;
        }
        _hasMore = snapshot.docs.length == _pageSize;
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

  List<TeacherStudentLink> _visibleLinks() {
    if (_searchQuery.isEmpty) return List<TeacherStudentLink>.unmodifiable(_links);
    final query = _searchQuery.toLowerCase();
    return _links
        .where((link) =>
            link.studentName.toLowerCase().contains(query) ||
            link.studentPhone.contains(_searchQuery))
        .toList();
  }
  
  void _performSearch() {
    setState(() {
      _searchQuery = _searchController.text.trim();
    });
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
        Expanded(child: _buildStudentsList(context)),
      ],
    );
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

    final visible = _visibleLinks();
    if (visible.isEmpty) {
      return _buildNoResultsState();
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: visible.length + (_hasMore ? 1 : 0),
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
  Widget _buildStudentCard(TeacherStudentLink link) {
    final meta = [
      if (link.groupName.trim().isNotEmpty) link.groupName.trim(),
      if (link.studentGrade.trim().isNotEmpty) link.studentGrade.trim(),
    ].join(' • ');

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(1.3)),
      child: TeacherStudentCard(
        name: link.studentName,
        phone: link.studentPhone,
        photoUrl: link.studentPhotoUrl,
        meta: meta,
        onTap: () => _viewStudentDetails(link),
      ),
    );
  }

  void _viewStudentDetails(TeacherStudentLink link) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentDetailScreen(
          studentId: link.studentId,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }
}

