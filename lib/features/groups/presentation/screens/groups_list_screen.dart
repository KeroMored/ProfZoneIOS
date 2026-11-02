import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/theme/app_colors.dart';

import '../../../../config/theme/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/feedback/success_animation.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerCard;
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../../../shared/widgets/animations/staggered_animations.dart';
import '../../data/models/group_model.dart';
import '../cubit/groups_cubit.dart';
import '../cubit/groups_state.dart';
import 'create_group_screen.dart';
import 'archived_groups_screen.dart';
import '../widgets/group_card.dart';
import '../widgets/groups_filter_bar.dart';
import '../widgets/groups_empty_state.dart';

class GroupsListScreen extends StatefulWidget {
  final String teacherId;

  const GroupsListScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<GroupsListScreen> createState() => _GroupsListScreenState();
}

class _GroupsListScreenState extends State<GroupsListScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _selectedGrade;
  GroupStatus? _selectedStatus = GroupStatus.active;
  late final GroupsCubit _groupsCubit;

  @override
  void initState() {
    super.initState();
    _groupsCubit = GroupsCubit(repository: getIt())
      ..loadGroups(
        teacherId: widget.teacherId,
        status: _selectedStatus,
      );
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh when returning to this screen
    if (ModalRoute.of(context)?.isCurrent == true) {
      _groupsCubit.refresh();
    }
  }

  @override
  void dispose() {
    _groupsCubit.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _groupsCubit.loadMoreGroups();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _groupsCubit,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Groups',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.archive, size: context.isMobile ? context.icon(6) : context.icon(5)),
              tooltip: 'المجموعات المؤرشفة',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArchivedGroupsScreen(
                      teacherId: widget.teacherId,
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: Icon(Icons.refresh, size: context.isMobile ? context.icon(6) : context.icon(5)),
              onPressed: () {
                _groupsCubit.refresh();
              },
            ),
          ],
        ),
        body: Column(
          children: [
            GroupsFilterBar(
              selectedGrade: _selectedGrade,
              selectedStatus: _selectedStatus,
              onGradeChanged: (grade) {
                setState(() => _selectedGrade = grade);
                _groupsCubit.filterByGrade(grade);
              },
              onStatusChanged: (status) {
                setState(() => _selectedStatus = status);
                _groupsCubit.filterByStatus(status);
              },
              teacherId: widget.teacherId,
            ),
            Expanded(
              child: BlocConsumer<GroupsCubit, GroupsState>(
                listener: (context, state) {
                  if (state is GroupsError) {
                    ErrorSnackBar.show(context, state.message);
                  } else if (state is GroupCreated) {
                    SuccessSnackBar.show(context, 'Group created successfully');
                  } else if (state is GroupDeleted) {
                    SuccessSnackBar.show(context, 'Group deleted successfully');
                  } else if (state is GroupArchived) {
                    SuccessSnackBar.show(context, 'Group status updated');
                  }
                },
                builder: (context, state) {
                  if (state is GroupsLoading) {
                    return GridView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: AppSpacing.md,
                        crossAxisSpacing: AppSpacing.md,
                        childAspectRatio: 1.1,
                      ),
                      itemCount: 6,
                      itemBuilder: (_, __) => ShimmerCard(),
                    );
                  }

                  if (state is GroupsError) {
                    return PremiumErrorState(
                      message: state.message,
                      onRetry: () {
                        _groupsCubit.loadGroups(
                          teacherId: widget.teacherId,
                          grade: _selectedGrade,
                          status: _selectedStatus,
                        );
                      },
                    );
                  }

                  if (state is GroupsLoaded || state is GroupsLoadingMore) {
                    final groups = state is GroupsLoaded
                        ? state.groups
                        : (state as GroupsLoadingMore).currentGroups;

                    if (groups.isEmpty) {
                      return GroupsEmptyState(
                        onCreatePressed: () => _showCreateGroupDialog(context),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async {
                        _groupsCubit.refresh();
                      },
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: groups.length +
                            (state is GroupsLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == groups.length) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }

                          return StaggeredListAnimation(
                            index: index,
                            child: GroupCard(
                              group: groups[index],
                              onTap: () => _navigateToGroupDetail(
                                context,
                                groups[index],
                              ),
                              onEdit: () => _showEditGroupDialog(
                                context,
                                groups[index],
                              ),
                              onDelete: () => _showDeleteConfirmation(
                                context,
                                groups[index],
                              ),
                              onArchive: () => _handleArchiveToggle(
                                context,
                                groups[index],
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
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showCreateGroupDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Create Group'),
        ),
      ),
    );
  }

  void _showCreateGroupDialog(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _groupsCubit,
          child: CreateGroupScreen(teacherId: widget.teacherId),
        ),
      ),
    );
    
    // Refresh if group was created
    if (result == true) {
      _groupsCubit.refresh();
    }
  }

  void _showEditGroupDialog(BuildContext context, GroupModel group) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _groupsCubit,
          child: CreateGroupScreen(
            teacherId: widget.teacherId,
            group: group,
          ),
        ),
      ),
    );
    
    // Refresh if group was updated
    if (result == true) {
      _groupsCubit.refresh();
    }
  }

  void _showDeleteConfirmation(BuildContext context, GroupModel group) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text(
          'Are you sure you want to delete "${group.name}"?\n\n'
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _handleArchiveToggle(BuildContext context, GroupModel group) {
    if (group.isArchived) {
      _groupsCubit.unarchiveGroup(group.id);
    } else {
      _groupsCubit.archiveGroup(group.id);
    }
  }

  void _navigateToGroupDetail(BuildContext context, GroupModel group) {
    context.push('/groups/${group.id}', extra: group);
  }
}

