import 'package:flutter/material.dart';

import '../../../../shared/widgets/teacher/teacher_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/attendance_cubit.dart';
import '../cubit/attendance_state.dart';

class SyncBadgeWidget extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;

  const SyncBadgeWidget({
    Key? key,
    required this.onPressed,
    this.isLoading = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AttendanceCubit, AttendanceState>(
      builder: (context, state) {
        final unsyncedCount = _getUnsyncedCount(state);
        final isSyncing = _isSyncing(state);

        print('🔔 SyncBadge - State: ${state.runtimeType}, Count: $unsyncedCount, Syncing: $isSyncing');

        return TeacherIconAction(
          icon: Icons.cloud_upload_rounded,
          tooltip: unsyncedCount > 0
              ? 'مزامنة ${unsyncedCount} حصة'
              : 'مفيش حصص محتاجة مزامنة',
          badge: unsyncedCount > 0
              ? (unsyncedCount > 9 ? '9+' : unsyncedCount.toString())
              : null,
          busy: isSyncing || isLoading,
          onPressed: onPressed,
        );
      },
    );
  }

  int _getUnsyncedCount(AttendanceState state) {
    if (state is SessionActive) {
      return state.unsyncedCount;
    } else if (state is SessionsLoaded) {
      return state.unsyncedCount;
    } else if (state is OfflineMode) {
      return state.unsyncedCount;
    }
    return 0;
  }

  bool _isSyncing(AttendanceState state) {
    return state is SyncInProgress;
  }
}
