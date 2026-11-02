import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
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

        return Stack(
          children: [
            IconButton(
              icon: isSyncing || isLoading
                  ? SizedBox(
                      width: context.w(5),
                      height: context.w(5),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(Icons.cloud_upload, size: context.icon(6)),
              onPressed: (isSyncing || isLoading) ? null : () {
                print('🔔 SyncBadge button pressed!');
                onPressed();
              },
              tooltip: unsyncedCount > 0
                  ? 'مزامنة $unsyncedCount حصة'
                  : 'لا توجد حصص للمزامنة',
            ),
            if (unsyncedCount > 0 && !isSyncing && !isLoading)
              Positioned(
                right: context.w(1),
                top: context.h(0.5),
                child: Container(
                  padding: EdgeInsets.all(context.w(1)),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(context.w(2.5)),
                  ),
                  constraints: BoxConstraints(
                    minWidth: context.w(5),
                    minHeight: context.w(5),
                  ),
                  child: Text(
                    unsyncedCount > 99 ? '99+' : unsyncedCount.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: context.f(2.5),
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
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
