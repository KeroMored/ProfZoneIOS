// ignore_for_file: avoid_print, use_super_parameters

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/exam_model.dart';
import '../widgets/exam_card.dart';

/// شاشة قائمة الامتحانات للمدرس مع Lazy Loading + Pagination
class ExamsListScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const ExamsListScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<ExamsListScreen> createState() => _ExamsListScreenState();
}

class _ExamsListScreenState extends State<ExamsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: context.h(7.5),
        title: const Text(
          'الامتحانات',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(text: 'المنشورة'),
            Tab(text: 'المسودات'),
            Tab(text: 'المؤرشفة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: المنشورة
          _ExamsTab(
            teacherId: widget.teacherId,
            status: ExamStatus.published,
            key: const ValueKey('published'),
          ),
          // Tab 2: المسودات
          _ExamsTab(
            teacherId: widget.teacherId,
            status: ExamStatus.draft,
            key: const ValueKey('draft'),
          ),
          // Tab 3: المؤرشفة
          _ExamsTab(
            teacherId: widget.teacherId,
            status: ExamStatus.archived,
            key: const ValueKey('archived'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        foregroundColor: Colors.white,
        onPressed: () async {
          final result = await context.push<bool>(
            '/create-exam',
            extra: {
              'teacherId': widget.teacherId,
              'teacherName': widget.teacherName,
            },
          );
          
          if (result == true && mounted) {
            // Reload will happen automatically via setState in tabs
          }
        },
        backgroundColor: AppColors.primary,
        icon: Icon(Icons.add, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
        label: Text(
          'إضافة امتحان',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: context.isMobile ? context.f(3.8) : context.f(3.5),
          ),
        ),
      ),
    );
  }
}

/// Widget للتاب مع Lazy Loading + Pagination
class _ExamsTab extends StatefulWidget {
  final String teacherId;
  final ExamStatus status;

  const _ExamsTab({
    Key? key,
    required this.teacherId,
    required this.status,
  }) : super(key: key);

  @override
  State<_ExamsTab> createState() => _ExamsTabState();
}

class _ExamsTabState extends State<_ExamsTab>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final List<ExamModel> _exams = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10; // ✅ عدد الامتحانات في كل صفحة

  @override
  bool get wantKeepAlive => true; // Keep state when switching tabs

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadFirstPage() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _exams.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('exams')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('status', isEqualTo: widget.status.name)
          .orderBy('createdAt', descending: true)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _exams.addAll(
            snapshot.docs.map((doc) => ExamModel.fromFirestore(doc)).toList(),
          );
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      print('Error loading first page: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('exams')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('status', isEqualTo: widget.status.name)
          .orderBy('createdAt', descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _exams.addAll(
            snapshot.docs.map((doc) => ExamModel.fromFirestore(doc)).toList(),
          );
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      print('Error loading more: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _refresh() async {
    await _loadFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    // Initial loading state
    if (_exams.isEmpty && _isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // Empty state
    if (_exams.isEmpty && !_isLoading) {
      return Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getEmptyIcon(),
                  size: 80,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  _getEmptyMessage(),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Refresh FAB
          Positioned(
            bottom: 16,
            left: 16,
            child: FloatingActionButton(
              onPressed: _refresh,
              backgroundColor: AppColors.primary,
              heroTag: 'refresh_${widget.status.name}',
               child: const Icon(Icons.refresh, color: Colors.white),
 ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _exams.length + (_hasMore && !_isLoading ? 0 : 0) + (_isLoading && _exams.isNotEmpty ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _exams.length) {
                // Loading indicator at bottom
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final exam = _exams[index];
              return ExamCard(
                exam: exam,
                onTap: () => _navigateToExamDetail(exam),
                onDelete: () => _deleteExam(exam.id),
              );
            },
          ),
        ),
        // Floating Action Button for Refresh
        Positioned(
          bottom: 16,
          left: 16,
          child: FloatingActionButton(
            onPressed: _isLoading ? null : _refresh,
            backgroundColor: _isLoading ? Colors.grey : AppColors.primary,
            heroTag: 'refresh_${widget.status.name}',
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.refresh, color: Colors.white),
          ),
        ),
      ],
    );
  }

  void _navigateToExamDetail(ExamModel exam) {
    context.push('/exam-detail', extra: exam);
  }

  Future<void> _deleteExam(String examId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا الامتحان؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection('exams')
            .doc(examId)
            .delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف الامتحان بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
          _refresh();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('حدث خطأ: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  IconData _getEmptyIcon() {
    switch (widget.status) {
      case ExamStatus.published:
        return Icons.quiz_outlined;
      case ExamStatus.draft:
        return Icons.drafts_outlined;
      case ExamStatus.archived:
        return Icons.archive_outlined;
    }
  }

  String _getEmptyMessage() {
    switch (widget.status) {
      case ExamStatus.published:
        return 'لا توجد امتحانات منشورة';
      case ExamStatus.draft:
        return 'لا توجد مسودات';
      case ExamStatus.archived:
        return 'لا توجد امتحانات مؤرشفة';
    }
  }
}

