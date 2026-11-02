// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../data/models/attendance_record_model.dart';
import '../../data/models/attendance_session_model.dart';
import '../cubit/attendance_cubit.dart';
import '../cubit/attendance_state.dart';
import '../widgets/student_attendance_item.dart';
import '../widgets/sync_indicator_widget.dart';

class ActiveSessionScreen extends StatefulWidget {
  final String sessionId;

  const ActiveSessionScreen({
    super.key,
    required this.sessionId,
  });

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  final _cubit = getIt<AttendanceCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadActiveSession(widget.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            'Mark Attendance',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            BlocBuilder<AttendanceCubit, AttendanceState>(
              builder: (context, state) {
                int unsyncedCount = 0;
                if (state is SessionActive) {
                  unsyncedCount = state.unsyncedCount;
                }
                return SyncIndicatorWidget(
                  unsyncedCount: unsyncedCount,
                  onSyncPressed: () => _cubit.syncAttendance(),
                );
              },
            ),
            IconButton(
              onPressed: () => _openQRScanner(context),
              icon: Icon(Icons.qr_code_scanner, size: context.isMobile ? context.icon(6) : context.icon(5)),
            ),
          ],
        ),
        body: BlocConsumer<AttendanceCubit, AttendanceState>(
          listener: (context, state) {
            if (state is AttendanceError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is AttendanceMarked) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Marked ${state.record.studentName} as ${state.record.status.name}',
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(milliseconds: 800),
                ),
              );
            } else if (state is SessionCompleted) {
              Navigator.of(context).pop();
            }
          },
          builder: (context, state) {
            if (state is AttendanceLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is SessionActive) {
              return Column(
                children: [
                  _buildSessionHeader(context, state.session),
                  _buildAttendanceStats(context, state.session),
                  const Divider(height: 1),
                  Expanded(
                    child: _buildStudentsList(state.records),
                  ),
                ],
              );
            }

            return const Center(child: Text('Session not found'));
          },
        ),
        bottomNavigationBar: _buildBottomBar(context),
      ),
    );
  }

  Widget _buildSessionHeader(
    BuildContext context,
    AttendanceSessionModel session,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.group, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                session.groupName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: session.isActive ? Colors.green : Colors.grey,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  session.status.name.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.subject, color: Colors.grey[600], size: 16),
              const SizedBox(width: 8),
              Text(
                session.subject,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(width: 16),
              Icon(Icons.schedule, color: Colors.grey[600], size: 16),
              const SizedBox(width: 8),
              Text(
                _formatTime(session.startTime),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceStats(
    BuildContext context,
    AttendanceSessionModel session,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            context,
            'Present',
            session.presentCount,
            Colors.green,
          ),
          _buildStatItem(
            context,
            'Absent',
            session.absentCount,
            Colors.red,
          ),
          _buildStatItem(
            context,
            'Late',
            session.lateCount,
            Colors.orange,
          ),
          _buildStatItem(
            context,
            'Excused',
            session.excusedCount,
            Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    int value,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildStudentsList(List<AttendanceRecordModel> records) {
    if (records.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No attendance records yet',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start marking attendance',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: records.length,
      itemBuilder: (context, index) {
        final record = records[index];
        return StudentAttendanceItem(
          record: record,
          onStatusChanged: (status) => _updateStatus(record, status),
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _openQRScanner(context),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan QR'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _completeSession(),
              icon: const Icon(Icons.check_circle),
              label: const Text('Complete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _updateStatus(
    AttendanceRecordModel record,
    AttendanceStatus newStatus,
  ) {
    _cubit.updateAttendanceStatus(
      recordId: record.id,
      sessionId: widget.sessionId,
      newStatus: newStatus,
    );
  }

  void _openQRScanner(BuildContext context) {
    Navigator.of(context).pushNamed('/attendance-qr-scanner');
  }

  void _completeSession() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete Session'),
        content: const Text('Mark this session as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _cubit.completeSession(widget.sessionId);
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }
}

