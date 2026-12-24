import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/live_session_model.dart';
import '../../data/models/live_attendance_model.dart';
import '../cubit/live_streaming_cubit.dart';

class LiveAttendanceScreen extends StatefulWidget {
  final LiveSessionModel liveSession;

  const LiveAttendanceScreen({
    super.key,
    required this.liveSession,
  });

  @override
  State<LiveAttendanceScreen> createState() => _LiveAttendanceScreenState();
}

class _LiveAttendanceScreenState extends State<LiveAttendanceScreen> {
  @override
  void initState() {
    super.initState();
    context.read<LiveStreamingCubit>().loadAttendance(widget.liveSession.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حضور الـ Live'),
      ),
      body: BlocBuilder<LiveStreamingCubit, LiveStreamingState>(
        builder: (context, state) {
          if (state.isLoadingAttendance) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.attendance.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<LiveStreamingCubit>().loadAttendance(widget.liveSession.id);
            },
            child: ListView(
              padding: EdgeInsets.all(context.w(4)),
              children: [
                // Summary card
                _buildSummaryCard(state.attendance),
                SizedBox(height: context.h(2)),

                // Title
                Text(
                  'قائمة الحضور',
                  style: TextStyle(
                    fontSize: context.sp(18),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: context.h(2)),

                // Attendance list
                ...state.attendance.map((attendance) {
                  return _buildAttendanceCard(attendance);
                }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: context.w(20),
            color: Colors.grey,
          ),
          SizedBox(height: context.h(2)),
          Text(
            'لا يوجد حضور مسجل',
            style: TextStyle(
              fontSize: context.sp(16),
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(List<LiveAttendanceModel> attendance) {
    final totalStudents = attendance.length;
    final totalMinutes = attendance.fold<int>(
      0,
      (sum, item) => sum + item.totalMinutes,
    );
    final averageMinutes = totalStudents > 0 ? totalMinutes ~/ totalStudents : 0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(context.w(4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ملخص الحضور',
              style: TextStyle(
                fontSize: context.sp(16),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.h(2)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  icon: Icons.people,
                  label: 'عدد الطلاب',
                  value: '$totalStudents',
                  color: Colors.blue,
                ),
                _buildSummaryItem(
                  icon: Icons.access_time,
                  label: 'متوسط المدة',
                  value: '$averageMinutes د',
                  color: Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 32),
        ),
        SizedBox(height: context.h(1)),
        Text(
          label,
          style: TextStyle(
            fontSize: context.sp(12),
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: context.sp(18),
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceCard(LiveAttendanceModel attendance) {
    return Card(
      margin: EdgeInsets.only(bottom: context.h(2)),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.all(context.w(4)),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withOpacity(0.1),
          child: Text(
            attendance.studentId.substring(0, 2).toUpperCase(),
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          'طالب ${attendance.studentId}',
          style: TextStyle(
            fontSize: context.sp(16),
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: context.h(0.5)),
            Row(
              children: [
                Icon(
                  Icons.login,
                  size: context.sp(14),
                  color: Colors.green,
                ),
                SizedBox(width: context.w(1)),
                Text(
                  'انضم: ${_formatTime(attendance.joinedAt)}',
                  style: TextStyle(
                    fontSize: context.sp(12),
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            if (attendance.leftAt != null) ...[
              SizedBox(height: context.h(0.5)),
              Row(
                children: [
                  Icon(
                    Icons.logout,
                    size: context.sp(14),
                    color: Colors.red,
                  ),
                  SizedBox(width: context.w(1)),
                  Text(
                    'غادر: ${_formatTime(attendance.leftAt)}',
                    style: TextStyle(
                      fontSize: context.sp(12),
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        trailing: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.w(3),
            vertical: context.h(1),
          ),
          decoration: BoxDecoration(
            color: _getDurationColor(attendance.totalMinutes).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${attendance.totalMinutes}',
                style: TextStyle(
                  fontSize: context.sp(18),
                  fontWeight: FontWeight.bold,
                  color: _getDurationColor(attendance.totalMinutes),
                ),
              ),
              Text(
                'دقيقة',
                style: TextStyle(
                  fontSize: context.sp(10),
                  color: _getDurationColor(attendance.totalMinutes),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return '--:--';

    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'م' : 'ص';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);

    return '$displayHour:$minute $period';
  }

  Color _getDurationColor(int minutes) {
    if (minutes >= 30) {
      return Colors.green;
    } else if (minutes >= 15) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }
}
