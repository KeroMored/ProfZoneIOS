import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PaginatedStudentsList extends StatefulWidget {
  final String teacherId;
  final String groupId;
  final Function(DocumentSnapshot) onStudentTap;
  final Function(DocumentSnapshot)? onStudentLongPress;

  const PaginatedStudentsList({
    super.key,
    required this.teacherId,
    required this.groupId,
    required this.onStudentTap,
    this.onStudentLongPress,
  });

  @override
  State<PaginatedStudentsList> createState() => _PaginatedStudentsListState();
}

class _PaginatedStudentsListState extends State<PaginatedStudentsList> {
  final ScrollController _scrollController = ScrollController();
  final List<DocumentSnapshot> _students = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10;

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
      _students.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final query = FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.groupId)
          .orderBy('studentName')
          .limit(_pageSize);

      final snapshot = await query.get();

      if (mounted) {
        setState(() {
          _students.addAll(snapshot.docs);
          _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          _hasMore = snapshot.docs.length == _pageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    setState(() => _isLoading = true);

    try {
      final query = FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.groupId)
          .orderBy('studentName')
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (mounted) {
        setState(() {
          _students.addAll(snapshot.docs);
          _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          _hasMore = snapshot.docs.length == _pageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_students.isEmpty && _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_students.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'لا يوجد طلاب في هذه المجموعة',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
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
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final studentDoc = _students[index];
          return _buildStudentCard(studentDoc);
        },
      ),
    );
  }

  Widget _buildStudentCard(DocumentSnapshot studentDoc) {
    final data = studentDoc.data() as Map<String, dynamic>;
    final studentName = data['studentName'] as String? ?? 'بدون اسم';
    final studentPhone = data['studentPhone'] as String? ?? '';
    final studentCode = data['studentCode'] as String? ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: Colors.blue[100],
          child: Text(
            studentName.isNotEmpty ? studentName[0].toUpperCase() : '؟',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ),
        title: Text(
          studentName,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (studentCode.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('الكود: $studentCode'),
            ],
            if (studentPhone.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('الهاتف: $studentPhone'),
            ],
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => widget.onStudentTap(studentDoc),
        onLongPress: widget.onStudentLongPress != null
            ? () => widget.onStudentLongPress!(studentDoc)
            : null,
      ),
    );
  }
}
