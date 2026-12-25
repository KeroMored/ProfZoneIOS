import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/models/student_model.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStudentCard;

class ArchivedStudentsScreen extends StatefulWidget {
  final String teacherId;

  const ArchivedStudentsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<ArchivedStudentsScreen> createState() => _ArchivedStudentsScreenState();
}

class _ArchivedStudentsScreenState extends State<ArchivedStudentsScreen> {
  /// 10 طلاب في المرة، والصفحة اللي بعدها بتبدأ من آخر مستند في اللي قبلها.
  static const int _pageSize = 10;

  final ScrollController _scrollController = ScrollController();
  final List<StudentModel> _students = [];

  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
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
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  /// استعلام الصفحة: الطلاب المؤرشفين بتوع المدرس ده، 10 في المرة.
  ///
  /// مفيش orderBy('name') هنا عن قصد: فلترين + ترتيب بالاسم محتاجين
  /// composite index جديد، وأي حد يفتح الشاشة قبل ما الإندكس يخلص بناؤه
  /// هيشوف خطأ. فبنقرا 10 بالترتيب الافتراضي (document id) وبنرتّبهم
  /// بالاسم جوه الصفحة، والكورسور بيفضل مظبوط.
  Query<Map<String, dynamic>> _pageQuery() {
    var query = FirebaseFirestore.instance
        .collection('students')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('isArchived', isEqualTo: true)
        .limit(_pageSize);

    final last = _lastDocument;
    if (last != null) {
      query = query.startAfterDocument(last);
    }
    return query;
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final snapshot = await _pageQuery().get();
      final items = _sorted(snapshot.docs);
      if (!mounted) return;
      setState(() {
        _students
          ..clear()
          ..addAll(items);
        _lastDocument = snapshot.docs.isEmpty ? null : snapshot.docs.last;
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
    if (_isLoading || _isLoadingMore || !_hasMore || _lastDocument == null) {
      return;
    }
    setState(() => _isLoadingMore = true);

    try {
      final snapshot = await _pageQuery().get();
      final items = _sorted(snapshot.docs);
      if (!mounted) return;
      final seen = _students.map((student) => student.id).toSet();
      setState(() {
        _students.addAll(items.where((student) => !seen.contains(student.id)));
        if (snapshot.docs.isNotEmpty) {
          _lastDocument = snapshot.docs.last;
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

  List<StudentModel> _sorted(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs.map((doc) => StudentModel.fromFirestore(doc)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// بعد الاسترجاع أو الحذف بنشيله من القايمة على طول، من غير قراءة جديدة.
  void _removeStudent(String studentId) {
    if (!mounted) return;
    setState(() => _students.removeWhere((student) => student.id == studentId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلاب المؤرشفون'),
        elevation: 0,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: List.generate(
          6,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ShimmerStudentCard(),
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            const Text('حدث خطأ في تحميل الطلاب'),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _loadFirstPage,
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
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _students.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _students.length) {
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
          return _buildStudentCard(context, _students[index]);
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
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            student.phone,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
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
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          student.grade,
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
      _removeStudent(studentId);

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
      _removeStudent(studentId);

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

