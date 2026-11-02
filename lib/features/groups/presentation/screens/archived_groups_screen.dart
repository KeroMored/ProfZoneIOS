import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart';
import '../../../../shared/widgets/states/premium_empty_state.dart';
import '../../data/models/group_model.dart';
import '../cubit/groups_cubit.dart';
import '../cubit/groups_state.dart';
import '../widgets/group_card.dart';

class ArchivedGroupsScreen extends StatefulWidget {
  final String teacherId;

  const ArchivedGroupsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<ArchivedGroupsScreen> createState() => _ArchivedGroupsScreenState();
}

class _ArchivedGroupsScreenState extends State<ArchivedGroupsScreen> {
  late final GroupsCubit _groupsCubit;

  @override
  void initState() {
    super.initState();
    _groupsCubit = GroupsCubit(repository: getIt());
    _loadArchivedGroups();
  }

  @override
  void dispose() {
    _groupsCubit.close();
    super.dispose();
  }

  void _loadArchivedGroups() {
    _groupsCubit.loadGroups(
      teacherId: widget.teacherId,
      status: GroupStatus.archived,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'المجموعات المؤرشفة',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocProvider.value(
        value: _groupsCubit,
        child: BlocBuilder<GroupsCubit, GroupsState>(
          builder: (context, state) {
            if (state is GroupsLoading) {
              return ListView.builder(
                padding: EdgeInsets.all(context.w(4)),
                itemCount: 6,
                itemBuilder: (_, __) => ShimmerGroupCard(),
              );
            }

            if (state is GroupsError) {
              return PremiumEmptyState(
                icon: Icons.refresh,
                title: 'تعذر تحميل المجموعات',
                subtitle: state.message,
                actionLabel: 'إعادة المحاولة',
                onAction: _loadArchivedGroups,
              );
            }

            if (state is GroupsLoaded) {
              final archivedGroups = state.groups;

              if (archivedGroups.isEmpty) {
                return const PremiumEmptyState(
                  icon: Icons.archive_outlined,
                  title: 'لا توجد مجموعات مؤرشفة',
                  subtitle: 'جميع مجموعاتك نشطة حالياً',
                );
              }

              return RefreshIndicator(
                onRefresh: () async => _loadArchivedGroups(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: archivedGroups.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GroupCard(
                        group: archivedGroups[index],
                        onTap: () {
                          // No tap action for archived groups
                        },
                        onEdit: () {
                          // Edit not allowed for archived groups
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('لا يمكن تعديل مجموعة مؤرشفة'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        },
                        onDelete: () => _showDeleteConfirmation(
                          context,
                          archivedGroups[index],
                        ),
                        onArchive: () => _handleUnarchive(
                          context,
                          archivedGroups[index],
                        ),
                      ),
                    );
                  },
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, GroupModel group) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف المجموعة'),
        content: Text(
          'هل أنت متأكد من حذف "${group.name}"؟\n\n'
          'لا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _groupsCubit.deleteGroup(group.id);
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

  void _handleUnarchive(BuildContext context, GroupModel group) {
    _groupsCubit.unarchiveGroup(group.id);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم إرجاع "${group.name}" من الأرشيف'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

