import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../data/models/attendance_session_model.dart';
import '../cubit/attendance_cubit.dart';
import '../cubit/attendance_state.dart';
import '../widgets/session_card.dart';
import '../widgets/sync_indicator_widget.dart';
import 'create_session_screen.dart';

class AttendanceSessionsScreen extends StatefulWidget {
  final String teacherId;

  const AttendanceSessionsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<AttendanceSessionsScreen> createState() =>
      _AttendanceSessionsScreenState();
}

class _AttendanceSessionsScreenState extends State<AttendanceSessionsScreen> {
  final _cubit = getIt<AttendanceCubit>();
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  void _loadSessions() {
    _cubit.loadSessions(
      teacherId: widget.teacherId,
      groupId: _selectedGroupId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Attendance Sessions',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            BlocBuilder<AttendanceCubit, AttendanceState>(
              builder: (context, state) {
                int unsyncedCount = 0;
                if (state is SessionsLoaded) {
                  unsyncedCount = state.unsyncedCount;
                }
                return SyncIndicatorWidget(
                  unsyncedCount: unsyncedCount,
                  onSyncPressed: () => _cubit.syncAttendance(),
                );
              },
            ),
            SizedBox(width: context.w(2)),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async => _loadSessions(),
          child: BlocConsumer<AttendanceCubit, AttendanceState>(
            listener: (context, state) {
              if (state is AttendanceError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.red,
                  ),
                );
              } else if (state is SessionCreated) {
                Navigator.of(context).pop();
                _loadSessions();
              } else if (state is SyncCompleted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.result.message),
                    backgroundColor: Colors.green,
                  ),
                );
                _loadSessions();
              }
            },
            builder: (context, state) {
              if (state is AttendanceLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is SessionsLoaded) {
                if (state.sessions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_busy,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No sessions yet',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Create your first session',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.sessions.length,
                  itemBuilder: (context, index) {
                    final session = state.sessions[index];
                    return SessionCard(
                      session: session,
                      onTap: () => _openSession(context, session),
                      onComplete: () => _completeSession(session.id),
                      onDelete: () => _deleteSession(session.id),
                    );
                  },
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _createSession(context),
          icon: const Icon(Icons.add),
          label: const Text('New Session'),
          backgroundColor: AppColors.primary,
        ),
      ),
    );
  }

  void _createSession(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => CreateSessionScreen(
        teacherId: widget.teacherId,
        onSessionCreated: _loadSessions,
      ),
    );
  }

  void _openSession(BuildContext context, AttendanceSessionModel session) {
    Navigator.of(context).pushNamed(
      '/active-session',
      arguments: session.id,
    );
  }

  void _completeSession(String sessionId) {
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
              _cubit.completeSession(sessionId);
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }

  void _deleteSession(String sessionId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text('Are you sure? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _cubit.deleteSession(sessionId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }
}

