import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

import '../../data/models/group_model.dart';
import '../../../attendance/presentation/screens/offline_attendance_scanner_screen.dart';
import '../../../students/presentation/screens/student_detail_screen.dart';
import '../../../students/presentation/screens/add_single_student_screen.dart';
import '../../../students/data/models/student_model.dart';
import 'add_students_to_group_screen.dart';
import '../../../../core/services/student_export_service.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart';

class GroupDetailScreen extends StatefulWidget {
  final GroupModel group;
  final String teacherId;

  const GroupDetailScreen({
    super.key,
    required this.group,
    required this.teacherId,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isExporting = false;

  /// تاب الطلاب وتاب الحصص بقوا صفحة صفحة (10 في المرة) بكورسور،
  /// واللي بعدهم بيتجاب لوحده مع السكرول. مفيش listener على المجموعة كلها.
  static const int _pageSize = 10;

  final ScrollController _studentsScroll = ScrollController();
  final ScrollController _sessionsScroll = ScrollController();

  final List<Map<String, dynamic>> _studentLinks = [];
  DocumentSnapshot<Map<String, dynamic>>? _studentsCursor;
  bool _studentsLoading = true;
  bool _studentsLoadingMore = false;
  bool _studentsHasMore = true;
  String? _studentsError;

  final List<Map<String, dynamic>> _sessions = [];
  DocumentSnapshot<Map<String, dynamic>>? _sessionsCursor;
  bool _sessionsLoading = false;
  bool _sessionsLoadingMore = false;
  bool _sessionsHasMore = true;
  bool _sessionsLoaded = false;
  String? _sessionsError;

  /// بيانات الطلاب اللي على الشاشة (الصورة/الاسم/التليفون) — بتتجاب باستعلام
  /// واحد للصفحة، بدل get() لكل كارت في كل rebuild.
  final Map<String, Map<String, dynamic>> _studentDocs = {};
  bool _loadingStudentDocs = false;

  @override
  void initState() {
    super.initState();
    _studentsScroll.addListener(_onStudentsScroll);
    _sessionsScroll.addListener(_onSessionsScroll);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    
    // ✅ تحميل الطلاب للكاش أول مرة (في الخلفية)
    _preloadStudentsToCache();

    // أول صفحة طلاب
    _loadStudentsPage(reset: true);
  }
  
  /// تحميل الطلاب للكاش أول مرة بذكاء
  ///
  /// ⚠️ ده اللي بيخلّي البحث بالاسم شغال أوفلاين في شاشة الحضور: الشاشة دي
  /// بتقرا من كاش Firestore بس (Source.cache)، والتحميل ده هو اللي بيملاه.
  /// مش بنلمسه — لو اتشال، البحث أوفلاين هيبقى فاضي.
  Future<void> _preloadStudentsToCache() async {
    try {
      print('🔄 Preloading students to Firestore cache...');
      
      // ✅ استخدام Source.server للتحميل الأولي فقط
      // ده هيحفظ البيانات في Firestore Persistence تلقائيًا
      await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('groupId', isEqualTo: widget.group.id)
          .where('teacherId', isEqualTo: widget.teacherId)
          .limit(200) // ✅ Reasonable limit for precaching (most groups < 200 students)
          .get(const GetOptions(source: Source.server));
      
      print('✅ Students preloaded to cache successfully');
    } catch (e) {
      // Silent fail - مش مشكلة لو فشل، هنقدر نقرأ من cache لو موجود
      print('⚠️ Could not preload students (maybe offline): $e');
    }
  }

  void _onTabChanged() {
    // تاب الحصص بيحمّل أول صفحة أول ما يتفتح
    if (_tabController.index == 1 && !_sessionsLoaded) {
      _loadSessionsPage(reset: true);
    }
    setState(() {}); // Rebuild to update FAB and AppBar actions
  }

  void _onStudentsScroll() {
    if (!_studentsScroll.hasClients) return;
    final position = _studentsScroll.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadStudentsPage();
    }
  }

  void _onSessionsScroll() {
    if (!_sessionsScroll.hasClients) return;
    final position = _sessionsScroll.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadSessionsPage();
    }
  }

  // ==================== صفحة الطلاب ====================

  Query<Map<String, dynamic>> _studentsQuery() {
    var query = FirebaseFirestore.instance
        .collection('teacher_student_links')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('groupId', isEqualTo: widget.group.id)
        .orderBy('studentName')
        .limit(_pageSize);
    final cursor = _studentsCursor;
    if (cursor != null) {
      query = query.startAfterDocument(cursor);
    }
    return query;
  }

  Future<void> _loadStudentsPage({bool reset = false}) async {
    if (!reset && (_studentsLoadingMore || !_studentsHasMore)) return;
    if (!reset && _studentsCursor == null) return;

    if (reset) {
      setState(() {
        _studentsLoading = true;
        _studentsError = null;
        _studentsCursor = null;
        _studentsHasMore = true;
        _studentLinks.clear();
      });
    } else {
      setState(() => _studentsLoadingMore = true);
    }

    try {
      // لو صفحة كاملة طلعت كلها غير نشطة بنكمل لحد 3 صفحات، عشان ما نقولش
      // «مفيش طلاب» وفيه طلاب بعدهم.
      var attempts = 0;
      var added = 0;
      do {
        attempts++;
        final snapshot = await _studentsQuery().get();
        final docs = snapshot.docs
            .map((doc) => <String, dynamic>{...doc.data(), 'id': doc.id})
            .where((data) => (data['isActive'] ?? true) == true)
            .toList();

        if (!mounted) return;
        final seen = _studentLinks.map((link) => link['id']).toSet();
        final fresh = docs.where((data) => !seen.contains(data['id'])).toList();

        setState(() {
          _studentLinks.addAll(fresh);
          if (snapshot.docs.isNotEmpty) _studentsCursor = snapshot.docs.last;
          _studentsHasMore = snapshot.docs.length == _pageSize;
          _studentsLoading = false;
          _studentsLoadingMore = false;
        });

        added += fresh.length;

        // بيانات الطلاب (الاسم/الصورة) باستعلام واحد للصفحة
        await _loadStudentsFor(
          docs
              .map((data) => data['studentId'] as String?)
              .whereType<String>()
              .toSet()
              .toList(),
        );

        if (added > 0 || !_studentsHasMore) break;
      } while (attempts < 3);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _studentsLoading = false;
        _studentsLoadingMore = false;
        _studentsError = e.toString();
      });
    }
  }

  // ==================== صفحة الحصص ====================

  Query<Map<String, dynamic>> _sessionsQuery() {
    var query = FirebaseFirestore.instance
        .collection('attendance_sessions')
        .where('groupId', isEqualTo: widget.group.id)
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('isSynced', isEqualTo: true)
        .orderBy('sessionDate', descending: true)
        .limit(_pageSize);
    final cursor = _sessionsCursor;
    if (cursor != null) {
      query = query.startAfterDocument(cursor);
    }
    return query;
  }

  Future<void> _loadSessionsPage({bool reset = false}) async {
    if (!reset && (_sessionsLoadingMore || !_sessionsHasMore)) return;
    if (!reset && _sessionsCursor == null) return;

    if (reset) {
      setState(() {
        _sessionsLoading = true;
        _sessionsError = null;
        _sessionsCursor = null;
        _sessionsHasMore = true;
        _sessions.clear();
      });
    } else {
      setState(() => _sessionsLoadingMore = true);
    }

    try {
      final snapshot = await _sessionsQuery().get();
      final docs = snapshot.docs
          .map((doc) => <String, dynamic>{...doc.data(), 'id': doc.id})
          .toList();

      if (!mounted) return;
      final seen = _sessions.map((session) => session['id']).toSet();
      setState(() {
        _sessions.addAll(docs.where((data) => !seen.contains(data['id'])));
        if (snapshot.docs.isNotEmpty) _sessionsCursor = snapshot.docs.last;
        _sessionsHasMore = snapshot.docs.length == _pageSize;
        _sessionsLoading = false;
        _sessionsLoadingMore = false;
        _sessionsLoaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sessionsLoading = false;
        _sessionsLoadingMore = false;
        _sessionsLoaded = true;
        _sessionsError = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _studentsScroll.removeListener(_onStudentsScroll);
    _studentsScroll.dispose();
    _sessionsScroll.removeListener(_onSessionsScroll);
    _sessionsScroll.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.group.name,
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Download button - only show in students tab
          if (_tabController.index == 0)
            IconButton(
              icon: Icon(Icons.download, size: context.isMobile ? context.icon(6) : context.icon(5)),
              tooltip: 'تحميل بيانات الطلاب',
              onPressed: _showDownloadOptions,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelStyle: TextStyle(
            fontSize: context.isMobile ? context.f(3.2) : context.f(2.8),
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: context.isMobile ? context.f(3) : context.f(2.6),
          ),
          isScrollable: false,
          labelPadding: EdgeInsets.symmetric(horizontal: context.w(2)),
          tabs: [
            Tab(
              icon: Icon(Icons.people, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
              text: 'الطلاب',
              height: context.h(9),
            ),
            Tab(
              icon: Icon(Icons.event_note, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
              text: 'الحصص',
              height: context.h(9),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStudentsTab(),
          _buildSessionsTab(),
        ],
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget? _buildFAB() {
    if (_tabController.index == 0) {
      // Students tab - show add students FAB
      return FloatingActionButton.extended(
        onPressed: _showAddStudentsDialog,
        heroTag: 'add_students',
        icon: Icon(Icons.person_add, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
        label: Text(
          'إضافة طلاب',
          style: TextStyle(fontSize: context.isMobile ? context.f(3.8) : context.f(3.5)),
        ),
        foregroundColor: Colors.white,
        backgroundColor: Theme.of(context).primaryColor,
      );
    } else {
      // Sessions tab - show new session FAB
      return FloatingActionButton.extended(
        onPressed: _startNewSession,
        heroTag: 'new_session',
        icon: Icon(Icons.qr_code_scanner, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
        label: Text(
          'حصة جديدة',
          style: TextStyle(fontSize: context.isMobile ? context.f(3.8) : context.f(3.5)),
        ),
        foregroundColor: Colors.white,
        backgroundColor: Theme.of(context).primaryColor,
      );
    }
  }

  /// إضافة الطلاب بقت صفحة كاملة فيها كل اختيارات الإضافة،
  /// مش شيت صغير فوق الصفحة.
  void _showAddStudentsDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddStudentsToGroupScreen(
          groupId: widget.group.id,
          groupName: widget.group.name,
          teacherId: widget.teacherId,
        ),
      ),
    ).then((_) {
      // نعيد أول صفحة بعد ما القائمة تتغيّر
      if (mounted) {
        _loadStudentsPage(reset: true);
      }
    });
  }

  void _startNewSession() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OfflineAttendanceScannerScreen(
          groupId: widget.group.id,
          groupName: widget.group.name,
          teacherId: widget.teacherId,
        ),
      ),
    ).then((_) {
      if (mounted) {
        _loadSessionsPage(reset: true);
      }
    });
  }

  Widget _buildStudentsTab() {
    if (_studentsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                'حدث خطأ في تحميل الطلاب',
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _loadStudentsPage(reset: true),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    if (_studentsLoading) {
      return _buildStudentsShimmer();
    }

    if (_studentLinks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.people_outline, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'لا يوجد طلاب في هذه المجموعة',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'اضغط زر "إضافة طلاب" للبدء',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadStudentsPage(reset: true),
      child: ListView.builder(
        controller: _studentsScroll,
        padding: EdgeInsets.all(context.w(4)),
        itemCount: _studentLinks.length + (_studentsHasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _studentLinks.length) {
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

          final data = Map<String, dynamic>.from(_studentLinks[index]);
          final studentId = data['studentId'] as String?;
          final studentData = studentId == null ? null : _studentDocs[studentId];
          if (studentData != null) {
            data['studentName'] =
                studentData['name'] ?? data['studentName'] ?? 'غير معروف';
            data['studentPhone'] =
                studentData['phone'] ?? data['studentPhone'] ?? '';
            data['studentPhotoUrl'] =
                studentData['profilePhotoUrl'] ?? data['studentPhotoUrl'];
          }

          return Padding(
            padding: EdgeInsets.only(bottom: context.h(1.5)),
            child: _buildStudentCard(data),
          );
        },
      ),
    );
  }

  Widget _buildStudentsShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ShimmerCard(width: 50, height: 50),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerCard(width: double.infinity, height: 16),
                        const SizedBox(height: 8),
                        ShimmerCard(width: 120, height: 14),
                      ],
                    ),
                  ),
                  ShimmerCard(width: 24, height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// بتقرا بيانات الطلاب المطلوبين باستعلام واحد لكل 30 معرّف (حد فايربيز
  /// في whereIn) وبتخزّنهم، فمفيش قراءة لكل كارت ولا مع كل rebuild.
  Future<void> _loadStudentsFor(List<String> ids) async {
    if (_loadingStudentDocs) return;
    final missing = ids
        .where((id) => id.isNotEmpty && !_studentDocs.containsKey(id))
        .toSet()
        .toList();
    if (missing.isEmpty) return;

    _loadingStudentDocs = true;
    try {
      for (var i = 0; i < missing.length; i += 30) {
        final chunk = missing.skip(i).take(30).toList();
        final snapshot = await FirebaseFirestore.instance
            .collection('students')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final doc in snapshot.docs) {
          _studentDocs[doc.id] = doc.data();
        }
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('group students batch load failed: $e');
    } finally {
      _loadingStudentDocs = false;
    }
  }

  Widget _buildStudentCard(Map<String, dynamic> data) {
    final name = data['studentName'] as String? ?? 'غير معروف';
    final phone = data['studentPhone'] as String? ?? '';
    final photoUrl = data['studentPhotoUrl'] as String?;
    final studentId = data['studentId'] as String? ?? '';
    final linkId = data['id'] as String? ?? ''; // Document ID

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(3)),
      ),
      child: InkWell(
        onTap: () => _openStudentDetails(studentId),
        onLongPress: () => _showStudentOptionsMenu(context, data, linkId),
        borderRadius: BorderRadius.circular(context.w(3)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.w(4),
            vertical: context.h(1.5),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: context.isMobile ? context.w(7) : context.w(6),
                backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                child: photoUrl == null
                    ? Icon(
                        Icons.person,
                        color: Theme.of(context).primaryColor,
                        size: context.isMobile ? context.icon(7) : context.icon(6),
                      )
                    : null,
              ),
              SizedBox(width: context.w(4)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (phone.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: context.h(0.5)),
                        child: Text(
                          phone,
                          style: TextStyle(
                            fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                            color: Colors.grey[600],
                          ),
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

  void _openStudentDetails(String studentId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentDetailScreen(
          studentId: studentId,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }

  void _showStudentOptionsMenu(BuildContext context, Map<String, dynamic> data, String linkId) {
    final name = data['studentName'] as String? ?? 'غير معروف';
    final studentId = data['studentId'] as String? ?? '';
    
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
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.blue),
              title: const Text('تعديل بيانات الطالب'),
              onTap: () {
                Navigator.pop(context);
                _editStudent(studentId, linkId);
              },
            ),
            ListTile(
              leading: const Icon(Icons.archive, color: Colors.orange),
              title: const Text(
                'أرشفة الطالب',
                style: TextStyle(color: Colors.orange),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmArchiveStudent(context, name, studentId);
              },
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline, color: Colors.red),
              title: const Text(
                'حذف الطالب من المجموعة',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmRemoveStudent(context, name, linkId);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove, color: Colors.orange),
              title: const Text(
                'حذف من طلابي',
                style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'سيبقى موجود عند المدرسين الآخرين',
                style: TextStyle(fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteStudent(context, name, studentId, linkId);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _editStudent(String studentId, String linkId) async {
    try {
      // Fetch student data
      final studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(studentId)
          .get();

      if (!studentDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ الطالب غير موجود'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final student = StudentModel.fromFirestore(studentDoc);

      if (!mounted) return;

      // Navigate to edit screen
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AddSingleStudentScreen(
            teacherId: widget.teacherId,
            existingStudent: student,
            linkId: linkId,
          ),
        ),
      );

      // Refresh if edited successfully
      if (result == true && mounted) {
        // StreamBuilder will auto-refresh
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmRemoveStudent(BuildContext context, String studentName, String linkId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الطالب من المجموعة'),
        content: Text(
          'هل تريد حذف "$studentName" من المجموعة؟\n\nسيتم فقط إزالته من هذه المجموعة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _removeStudentFromGroup(linkId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _confirmArchiveStudent(BuildContext context, String studentName, String studentId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('أرشفة الطالب'),
        content: Text(
          'هل تريد أرشفة "$studentName"؟\n\nسيتم إخفاؤه من القوائم ويمكن استرجاعه لاحقاً.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _archiveStudent(studentId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('أرشفة'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteStudent(BuildContext context, String studentName, String studentId, String linkId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ حذف من طلابك'),
        content: Text(
          'هل تريد حذف "$studentName" من قائمة طلابك؟\n\n'
          '📌 ملحوظة:\n'
          '• سيتم حذف الطالب من قائمة طلابك فقط\n'
          '• سيبقى الطالب موجود عند المدرسين الآخرين\n'
          '• يمكنك إضافته مرة أخرى لاحقاً',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteStudentPermanently(studentId, linkId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف نهائياً'),
          ),
        ],
      ),
    );
  }

  Future<void> _archiveStudent(String studentId) async {
    try {
      await FirebaseFirestore.instance
          .collection('students')
          .doc(studentId)
          .update({
        'isArchived': true,
        'archivedAt': FieldValue.serverTimestamp(),
      });

      // Update all teacher_student_links for this student
      final links = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: studentId)
          .get();

      for (var link in links.docs) {
        await link.reference.update({'isActive': false});
      }

      if (mounted) {
        _loadStudentsPage(reset: true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم أرشفة الطالب بنجاح'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ في الأرشفة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteStudentPermanently(String studentId, String linkId) async {
    try {
      // ✅ حذف آمن: حذف كل العلاقات بين المدرس والطالب
      // من جميع المجموعات بتاعة المدرس
      
      // Get all links for this teacher and student
      final allLinksQuery = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('studentId', isEqualTo: studentId)
          .get();
      
      // Delete all links and update group counts
      final batch = FirebaseFirestore.instance.batch();
      final groupIds = <String>{};
      
      for (final linkDoc in allLinksQuery.docs) {
        final groupId = linkDoc.data()['groupId'] as String?;
        if (groupId != null && groupId.isNotEmpty) {
          groupIds.add(groupId);
        }
        
        // Delete this link
        batch.delete(linkDoc.reference);
      }
      
      // Decrement studentCount in all affected groups
      for (final groupId in groupIds) {
        final groupRef = FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId);
        
        batch.update(groupRef, {
          'studentCount': FieldValue.increment(-1),
        });
      }
      
      // Execute batch
      await batch.commit();

      if (mounted) {
        _loadStudentsPage(reset: true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ تم حذف الطالب من جميع مجموعاتك (${allLinksQuery.docs.length} مجموعة)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ في الحذف: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _removeStudentFromGroup(String linkId) async {
    try {
      // Get link document first to get old groupId
      final linkDoc = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .doc(linkId)
          .get();
      
      final oldGroupId = linkDoc.data()?['groupId'] as String?;
      
      // Update link: clear groupId and groupName
      await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .doc(linkId)
          .update({
        'groupId': '',
        'groupName': '',
      });

      // Decrement studentCount in group
      if (oldGroupId != null && oldGroupId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('groups')
            .doc(oldGroupId)
            .update({
          'studentCount': FieldValue.increment(-1),
        });
      }

      if (mounted) {
        _loadStudentsPage(reset: true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم حذف الطالب من المجموعة'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ في الحذف: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildSessionsTab() {
    // Only load sessions when tab is active
    if (_tabController.index != 1) {
      return const SizedBox();
    }

    if (_sessionsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'حدث خطأ في تحميل الحصص',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _loadSessionsPage(reset: true),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    if (_sessionsLoading) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ShimmerCard(width: 40, height: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerCard(width: 120, height: 16),
                              const SizedBox(height: 8),
                              ShimmerCard(width: 80, height: 14),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ShimmerCard(width: double.infinity, height: 14),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    if (_sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_busy, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'لا توجد حصص متزامنة',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'قم بإنشاء حصة جديدة ومزامنتها',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadSessionsPage(reset: true),
      child: ListView.builder(
        controller: _sessionsScroll,
        padding: const EdgeInsets.all(16),
        itemCount: _sessions.length + (_sessionsHasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _sessions.length) {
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
          final data = Map<String, dynamic>.from(_sessions[index]);
          final sessionId = data['id'] as String? ?? '';
          return _buildSessionCard(data, sessionId);
        },
      ),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> data, String sessionId) {
    final sessionDate = (data['sessionDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final attendanceCount = data['attendanceCount'] as int? ?? 0;
    final totalStudents = data['totalStudents'] as int? ?? 0;
    final attendanceRate = totalStudents > 0
        ? (attendanceCount / totalStudents * 100)
        : 0.0;

    final rateColor = attendanceRate >= 80
        ? Colors.green
        : attendanceRate >= 60
            ? Colors.orange
            : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _openSessionDetails(sessionId),
        onLongPress: () => _showSessionOptions(context, sessionId, sessionDate),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: rateColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.event_available,
                  color: rateColor,
                  size: 28,
                ),
              ),
              
              const SizedBox(width: 16),
              
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sessionDate.day}/${sessionDate.month}/${sessionDate.year}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${sessionDate.hour}:${sessionDate.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.people, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          'حضر $attendanceCount طالب',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: rateColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${attendanceRate.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: rateColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSessionOptions(BuildContext context, String sessionId, DateTime sessionDate) {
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
                'حصة ${sessionDate.day}/${sessionDate.month}/${sessionDate.year}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text(
                'حذف الحصة',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteSession(context, sessionId, sessionDate);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteSession(BuildContext context, String sessionId, DateTime sessionDate) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الحصة'),
        content: Text(
          'هل تريد حذف حصة ${sessionDate.day}/${sessionDate.month}/${sessionDate.year}؟\n\n'
          'سيتم حذف سجل الحضور الخاص بها.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteSession(sessionId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSession(String sessionId) async {
    try {
      // Delete session document
      await FirebaseFirestore.instance
          .collection('attendance_sessions')
          .doc(sessionId)
          .delete();

      // Delete related attendance records
      final attendances = await FirebaseFirestore.instance
          .collection('attendance')
          .where('sessionId', isEqualTo: sessionId)
          .limit(500) // ✅ Safety limit for deletion (most sessions < 500 records)
          .get();

      for (var doc in attendances.docs) {
        await doc.reference.delete();
      }

      if (mounted) {
        _loadSessionsPage(reset: true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم حذف الحصة بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ في الحذف: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _openSessionDetails(String sessionId) {
    // فتح Scanner لإضافة طلاب متأخرين
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OfflineAttendanceScannerScreen(
          groupId: widget.group.id,
          groupName: widget.group.name,
          teacherId: widget.teacherId,
          existingSessionId: sessionId, // ← استخدام الحصة الموجودة
        ),
      ),
    );
  }


  /// عرض خيارات التحميل: Excel أو PDF
  void _showDownloadOptions() {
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
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'اختر نوع التحميل',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.table_chart, color: Colors.green),
              ),
              title: const Text('تحميل بيانات Excel'),
              subtitle: const Text('ملف Excel يحتوي على بيانات الطلاب وإحصائيات الحضور'),
              onTap: () {
                Navigator.pop(context);
                _exportGroupStudentsToExcel();
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.picture_as_pdf, color: Colors.red),
              ),
              title: const Text('تحميل QR Codes - PDF'),
              subtitle: const Text('ملف PDF يحتوي على QR code لكل طالب'),
              onTap: () {
                Navigator.pop(context);
                _exportStudentQRCodesPDF();
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// تصدير QR codes للطلاب كملف PDF
  Future<void> _exportStudentQRCodesPDF() async {
    if (_isExporting) return;

    setState(() => _isExporting = true);

    try {
      // جلب بيانات الطلاب - نستخدم Source.server للحصول على أحدث البيانات
      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.group.id)
          .limit(500) // ✅ Safety limit for PDF export (most groups < 500 students)
          // Removed isActive filter to match the students list display
          .get(const GetOptions(source: Source.server));

      if (studentsSnapshot.docs.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ لا يوجد طلاب في المجموعة'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isExporting = false);
        return;
      }

      // عرض مؤشر التحميل بعد ما نعرف عدد الطلاب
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
              Text('⏳ جاري إنشاء ${studentsSnapshot.docs.length} كارنيه...'),
            ],
          ),
          duration: const Duration(seconds: 60),
          backgroundColor: AppColors.primary,
        ),
      );

      // تجهيز بيانات الطلاب - نجيب البيانات من students collection مباشرة
      final List<StudentExportData> students = [];
      
      print('📋 Processing ${studentsSnapshot.docs.length} students...');
      
      // نجمع كل الـ futures ونشغلها parallel بدل sequential
      final List<Future<StudentExportData>> studentFutures = [];
      
      for (final doc in studentsSnapshot.docs) {
        final data = doc.data();
        final studentId = data['studentId'] as String? ?? '';
        
        // نعمل Future لكل طالب
        studentFutures.add(_fetchStudentExportData(studentId, data));
      }
      
      // ننتظر كل الطلاب مرة واحدة (parallel execution)
      try {
        final fetchedStudents = await Future.wait(
          studentFutures,
          eagerError: false, // متوقفش لو طالب واحد فشل
        );
        students.addAll(fetchedStudents);
        print('✅ Successfully fetched ${students.length} students');
      } catch (e) {
        print('⚠️ Some students failed to fetch: $e');
        // نكمل بالطلاب اللي نجحوا
      }

      // توليد ملف PDF
      print('📄 Starting PDF generation for ${students.length} students...');
      final pdfFile = await StudentExportService.generateStudentQRCodesPDF(
        students: students,
        groupName: widget.group.name,
      );
      print('✅ PDF file created: ${pdfFile.path}');

      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();

      // مشاركة الملف
      print('📤 Attempting to share file...');
      await StudentExportService.shareFile(
        pdfFile,
        subject: 'QR Codes - ${widget.group.name}',
        text: 'ملف PDF يحتوي على QR codes لطلاب المجموعة',
      );
      print('✅ File shared successfully');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ تم إنشاء PDF لـ ${students.length} طالب'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e, stackTrace) {
      print('❌ Error in _exportStudentQRCodesPDF: $e');
      print('Stack trace: $stackTrace');
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      
      // رسالة خطأ أوضح
      String errorMessage = 'خطأ في إنشاء PDF';
      if (e.toString().contains('studentCard.png')) {
        errorMessage = 'ملف القالب (studentCard.png) غير موجود';
      } else if (e.toString().contains('Zain')) {
        errorMessage = 'ملفات الخطوط العربية غير موجودة';
      } else if (e.toString().contains('QR')) {
        errorMessage = 'خطأ في إنشاء QR Code';
      } else if (e.toString().contains('timeout') || e.toString().contains('Timeout')) {
        errorMessage = 'انتهت مهلة جلب البيانات - حاول مرة أخرى';
      } else {
        errorMessage = 'خطأ: ${e.toString().substring(0, e.toString().length > 100 ? 100 : e.toString().length)}';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ $errorMessage'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  /// تصدير بيانات الطلاب إلى Excel (الدالة القديمة المحسنة)
  Future<void> _exportGroupStudentsToExcel() async {
    if (_isExporting) return;

    setState(() => _isExporting = true);

    try {
      // Show loading indicator
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Text('جاري تصدير البيانات...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );

      // Fetch students data from Firestore - نستخدم Source.server للحصول على أحدث البيانات
      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.group.id)
          .limit(500) // ✅ Safety limit for export (most groups < 500 students)
          // Removed isActive filter to match the students list display
          .get(const GetOptions(source: Source.server));

      if (studentsSnapshot.docs.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ لا يوجد طلاب في المجموعة'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isExporting = false);
        return;
      }

      // Create Excel workbook
      final excel = Excel.createExcel();
      final sheet = excel['طلاب المجموعة'];

      // Header style
      final headerStyle = CellStyle(
        bold: true,
        fontSize: 12,
        backgroundColorHex: ExcelColor.fromHexString('#4285F4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );

      // Add headers
      final headers = [
        'الاسم',
        'كود الطالب',
        'التليفون',
        'ولي الأمر',
        'الصف',
        'إجمالي الحصص',
        'حاضر',
        'غائب',
        'متأخر',
        'نسبة الحضور %',
      ];

      for (int i = 0; i < headers.length; i++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      // Add group info row
      sheet.merge(CellIndex.indexByString('A2'), CellIndex.indexByString('J2'));
      final groupInfoCell = sheet.cell(CellIndex.indexByString('A2'));
      groupInfoCell.value = TextCellValue(
        'المجموعة: ${widget.group.name} | التاريخ: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
      );
      groupInfoCell.cellStyle = CellStyle(
        bold: true,
        fontSize: 11,
        backgroundColorHex: ExcelColor.fromHexString('#E8F0FE'),
        horizontalAlign: HorizontalAlign.Center,
      );

      // Add data rows
      int rowIndex = 3; // Start after header and group info
      for (final doc in studentsSnapshot.docs) {
        final data = doc.data();
        
        final studentId = data['studentId'] as String? ?? '';
        String studentName = data['studentName'] as String? ?? '';
        final studentPhone = data['studentPhone'] as String? ?? '';
        final studentGrade = data['studentGrade'] as String? ?? '';
        
        // Get student code and latest name from student document using Source.server
        String studentCode = '';
        String parentPhone = '';
        try {
          final studentDoc = await FirebaseFirestore.instance
              .collection('students')
              .doc(studentId)
              .get(const GetOptions(source: Source.server));
          
          if (studentDoc.exists) {
            final studentData = studentDoc.data()!;
            studentCode = studentData['studentCode'] as String? ?? studentId;
            parentPhone = studentData['parentPhone'] as String? ?? '';
            // نأخذ الاسم من الـ students collection (المصدر الأساسي)
            studentName = studentData['studentName'] as String? ?? studentName;
          }
        } catch (e) {
          studentCode = studentId.substring(0, 6.clamp(0, studentId.length));
          parentPhone = '';
        }

        // Get attendance stats from link
        final totalSessions = data['totalSessions'] as int? ?? 0;
        final presentCount = data['presentCount'] as int? ?? 0;
        final absentCount = data['absentCount'] as int? ?? 0;
        final lateCount = data['lateCount'] as int? ?? 0;
        final attendanceRate = data['attendanceRate'] as double? ?? 0.0;

        // Add row data
        final rowData = [
          studentName,
          studentCode,
          studentPhone,
          parentPhone,
          studentGrade,
          totalSessions.toString(),
          presentCount.toString(),
          absentCount.toString(),
          lateCount.toString(),
          '${attendanceRate.toStringAsFixed(1)}%',
        ];

        for (int i = 0; i < rowData.length; i++) {
          final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: rowIndex));
          cell.value = TextCellValue(rowData[i]);
          
          // Alternate row colors
          if (rowIndex % 2 == 0) {
            cell.cellStyle = CellStyle(
              backgroundColorHex: ExcelColor.fromHexString('#F9F9F9'),
            );
          }
        }

        rowIndex++;
      }

      // Add summary row
      rowIndex++; // Empty row
      final summaryRow = rowIndex;
      sheet.merge(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow),
        CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: summaryRow),
      );
      
      final summaryCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow));
      summaryCell.value = TextCellValue('إجمالي عدد الطلاب: ${studentsSnapshot.docs.length}');
      summaryCell.cellStyle = CellStyle(
        bold: true,
        fontSize: 11,
        backgroundColorHex: ExcelColor.fromHexString('#E8F0FE'),
        horizontalAlign: HorizontalAlign.Center,
      );

      // Save file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'طلاب_${widget.group.name.replaceAll(' ', '_')}_$timestamp.xlsx';
      final filePath = '${directory.path}/$fileName';
      
      final file = File(filePath);
      final bytes = excel.encode();
      
      if (bytes != null) {
        await file.writeAsBytes(bytes);
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        
        // Share the file
        await Share.shareXFiles(
          [XFile(filePath)],
          subject: 'قائمة طلاب ${widget.group.name}',
          text: 'قائمة طلاب المجموعة مع إحصائيات الحضور',
        );
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ تم تصدير ${studentsSnapshot.docs.length} طالب'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('فشل في إنشاء ملف Excel');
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

  /// Helper function لجلب بيانات طالب واحد (للتشغيل parallel)
  Future<StudentExportData> _fetchStudentExportData(
    String studentId,
    Map<String, dynamic> linkData,
  ) async {
    String studentCode = '';
    String parentPhone = '';
    String studentName = linkData['studentName'] as String? ?? '';
    
    try {
      final studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(studentId)
          .get(const GetOptions(source: Source.server))
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () {
              print('⚠️ Timeout fetching student $studentId');
              throw TimeoutException('Timeout');
            },
          );
      
      if (studentDoc.exists) {
        final studentData = studentDoc.data()!;
        studentName = studentData['studentName'] as String? ?? studentName;
        studentCode = studentData['studentCode'] as String? ?? '';
        parentPhone = studentData['parentPhone'] as String? ?? '';
      } else {
        print('⚠️ Student $studentId not found, using link data');
      }
    } catch (e) {
      print('❌ Error fetching student $studentId: $e');
      // نستخدم البيانات من teacher_student_links
    }
    
    return StudentExportData(
      studentId: studentId,
      studentName: studentName,
      studentCode: studentCode,
      studentPhone: linkData['studentPhone'] as String? ?? '',
      parentPhone: parentPhone,
      studentGrade: linkData['studentGrade'] as String? ?? '',
      groupName: widget.group.name,
      totalSessions: linkData['totalSessions'] as int? ?? 0,
      presentCount: linkData['presentCount'] as int? ?? 0,
      absentCount: linkData['absentCount'] as int? ?? 0,
      lateCount: linkData['lateCount'] as int? ?? 0,
      attendanceRate: (linkData['attendanceRate'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

