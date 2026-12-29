// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/datasources/attendance_local_datasource.dart';
import '../../data/models/attendance_record_local.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart'
    show ProfessionalShimmer;
import 'dart:async';
import '../../domain/services/attendance_count_service.dart';

class AttendanceListScreen extends StatefulWidget {
  final String sessionId;
  final String groupName;

  const AttendanceListScreen({
    super.key,
    required this.sessionId,
    required this.groupName,
  });

  @override
  State<AttendanceListScreen> createState() => _AttendanceListScreenState();
}

class _AttendanceListScreenState extends State<AttendanceListScreen> {
  late final AttendanceLocalDataSource _localDataSource;
  final ScrollController _scrollController = ScrollController();

  List<AttendanceRecordLocal> _attendances = [];
  bool _isLoading = true;
  int _currentPage = 0;
  static const int _pageSize = 20;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _localDataSource = getIt<AttendanceLocalDataSource>();
    _scrollController.addListener(_onScroll);
    _loadAttendances();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      if (!_isLoading && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadAttendances() async {
    setState(() => _isLoading = true);

    try {
      // Always load local unsynced records
      final localRecords = await _localDataSource.getRecentAttendances(
        widget.sessionId,
        1000,
      );

      // Try to fetch from Firestore (synced records) if online
      List<AttendanceRecordLocal> firestoreRecords = [];
      try {
        firestoreRecords = await _loadFromFirestore();
      } catch (e) {
        // Offline or error - just use local records
        print('Could not load from Firestore: $e');
      }

      // Merge: Unsynced (local) first, then synced (firestore)
      final allRecords = <String, AttendanceRecordLocal>{};

      // Add Firestore records (synced)
      for (var record in firestoreRecords) {
        allRecords[record.studentId] = record;
      }

      // Add local records (unsynced) - will override if duplicate
      for (var record in localRecords) {
        allRecords[record.studentId] = record;
      }

      // Sort: Unsynced first, then by time (newest first)
      final sortedList = allRecords.values.toList()
        ..sort((a, b) {
          // Unsynced records first
          if (!a.isSynced && b.isSynced) return -1;
          if (a.isSynced && !b.isSynced) return 1;
          // Then sort by time (newest first)
          return b.scannedAt.compareTo(a.scannedAt);
        });

      setState(() {
        _attendances = sortedList;
        _hasMore = false;
        _isLoading = false;
      });

      // الرقم اللي على كارت الحصة لازم يطابق السجلات اللي هنا. لو مختلف
      // (حصة قديمة اتزامنت قبل إصلاح العدّاد) بنصححه مرة واحدة، ولو مطابق
      // مفيش أي كتابة.
      unawaited(_repairStoredCountIfNeeded(firestoreRecords.length));
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
        );
      }
    }
  }

  /// بتقارن العدّاد المخزّن على الحصة بعدد السجلات الحقيقي وتصلحه لو مختلف.
  /// قراءة واحدة، وكتابة واحدة بس لما يكون فيه فرق.
  Future<void> _repairStoredCountIfNeeded(int actualCount) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('attendance_sessions')
          .doc(widget.sessionId)
          .get();
      if (!snapshot.exists) return;

      final stored = snapshot.data()?['attendanceCount'] as int?;
      if (stored == actualCount) return;

      await AttendanceCountService().repairSession(
        sessionId: widget.sessionId,
      );
    } catch (_) {
      // أوفلاين أو صلاحيات: الحصة هتتصحح أول مزامنة أو تعديل
    }
  }

  Future<List<AttendanceRecordLocal>> _loadFromFirestore() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('attendance_records')
          .where('sessionId', isEqualTo: widget.sessionId)
          .orderBy('markedAt', descending: true)
          .limit(
              100) // ✅ Reduced from 1000 to 100 (reasonable for most sessions)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return AttendanceRecordLocal(
          recordId: doc.id,
          sessionId: data['sessionId'] ?? '',
          studentId: data['studentId'] ?? '',
          studentName: data['studentName'] ?? 'طالب',
          studentCode: data['studentCode'] ?? '',
          scannedAt:
              (data['markedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isSynced: true,
        );
      }).toList();
    } catch (e) {
      print('Error loading from Firestore: $e');
      return [];
    }
  }

  Future<void> _loadMore() async {
    // For simplicity, we're just loading all records
    // In a real app, you'd implement proper pagination with offset
    setState(() => _isLoading = true);

    try {
      final newRecords = await _localDataSource.getRecentAttendances(
        widget.sessionId,
        (_currentPage + 1) * _pageSize,
      );

      setState(() {
        _attendances = newRecords;
        _currentPage++;
        _hasMore = newRecords.length == (_currentPage + 1) * _pageSize;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'قائمة الحضور',
              style: TextStyle(
                  fontSize: context.isMobile ? context.f(4.5) : context.f(4)),
            ),
            Text(
              widget.groupName,
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.5) : context.f(3.2),
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        toolbarHeight: context.isMobile ? context.h(9) : context.h(8),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading && _attendances.isEmpty
          ? _buildLoadingState()
          : _attendances.isEmpty
              ? _buildEmptyState()
              : _buildAttendanceList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'لا يوجد حضور حتى الآن',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ابدأ بمسح QR للطلاب',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: [
        // Stats Header Shimmer
        Container(
          margin: const EdgeInsets.all(16),
          child: ProfessionalShimmer(
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        // Attendance Cards Shimmer
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 6,
            itemBuilder: (_, __) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: ProfessionalShimmer(
                child: Container(
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceList() {
    return Column(
      children: [
        _buildStatsHeader(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadAttendances,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _attendances.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _attendances.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: ProfessionalShimmer(
                      child: Container(
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  );
                }

                final record = _attendances[index];
                // Numbering: oldest = 1, newest (at top) = total
                // Since list is sorted newest first, reverse the number
                final displayNumber = _attendances.length - index;
                return _buildAttendanceCard(record, displayNumber);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsHeader() {
    final syncedCount = _attendances.where((r) => r.isSynced).length;
    final unsyncedCount = _attendances.length - syncedCount;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[400]!, Colors.blue[600]!],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.people,
            label: 'الحاضرين',
            value: '${_attendances.length}',
            color: Colors.white,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          _buildStatItem(
            icon: Icons.check_circle,
            label: 'مزامن',
            value: '$syncedCount',
            color: Colors.white,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          _buildStatItem(
            icon: Icons.pending,
            label: 'قيد الانتظار',
            value: '$unsyncedCount',
            color: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceCard(AttendanceRecordLocal record, int number) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Number Badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Student Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.studentName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الكود: ${record.studentCode}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('HH:mm:ss').format(record.scannedAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Sync Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: record.isSynced ? Colors.green[50] : Colors.orange[50],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    record.isSynced ? Icons.check_circle : Icons.pending,
                    size: 16,
                    color: record.isSynced ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    record.isSynced ? 'مزامن' : 'في الانتظار',
                    style: TextStyle(
                      fontSize: 12,
                      color: record.isSynced
                          ? Colors.green[700]
                          : Colors.orange[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
