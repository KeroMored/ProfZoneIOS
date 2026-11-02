import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/animations/page_transition.dart';
import '../../../../shared/widgets/dialogs/premium_dialog.dart';
import '../../../../shared/widgets/feedback/success_animation.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerListItem;
import '../../../../shared/widgets/refresh/premium_refresh_indicator.dart';
import '../../../../shared/widgets/states/premium_empty_state.dart';
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../data/models/homework_model.dart';
import '../cubit/homework_cubit.dart';
import '../cubit/homework_state.dart';
import '../widgets/homework_card.dart';

class HomeworkListScreen extends StatefulWidget {
  final String teacherId;

  const HomeworkListScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<HomeworkListScreen> createState() => _HomeworkListScreenState();
}

class _HomeworkListScreenState extends State<HomeworkListScreen>
    with SingleTickerProviderStateMixin {
  final _cubit = getIt<HomeworkCubit>();
  final _activeScrollController = ScrollController();
  final _archivedScrollController = ScrollController();
  late TabController _tabController;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadHomework();
    _activeScrollController.addListener(_onActiveScroll);
    _archivedScrollController.addListener(_onArchivedScroll);
  }

  void _onActiveScroll() {
    if (_isBottomReached(_activeScrollController) && !_isLoadingMore) {
      _loadMoreHomework();
    }
  }

  void _onArchivedScroll() {
    if (_isBottomReached(_archivedScrollController) && !_isLoadingMore) {
      _loadMoreHomework();
    }
  }

  bool _isBottomReached(ScrollController controller) {
    if (!controller.hasClients) return false;
    final maxScroll = controller.position.maxScrollExtent;
    final currentScroll = controller.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  void _loadMoreHomework() {
    setState(() => _isLoadingMore = true);
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() => _isLoadingMore = false);
    });
  }

  void _loadHomework() {
    _cubit.loadHomework(widget.teacherId, refresh: true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _activeScrollController.dispose();
    _archivedScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Homework'),
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Active'),
              Tab(text: 'Archived'),
            ],
          ),
        ),
        body: PremiumRefreshIndicator(
          onRefresh: () async => _loadHomework(),
          child: BlocConsumer<HomeworkCubit, HomeworkState>(
            listener: (context, state) {
              if (state is HomeworkError) {
                ErrorSnackBar.show(context, state.message);
              } else if (state is HomeworkCreated) {
                SuccessSnackBar.show(context, 'Homework created successfully');
              } else if (state is HomeworkDeleted) {
                SuccessSnackBar.show(context, 'Homework deleted');
              } else if (state is HomeworkArchived) {
                SuccessSnackBar.show(context, 'Homework archived');
                _loadHomework();
              }
            },
            builder: (context, state) {
              if (state is HomeworkLoading && !_isLoadingMore) {
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: 6,
                  itemBuilder: (_, __) => ShimmerListItem(),
                );
              }

              if (state is HomeworkError) {
                return PremiumErrorState(
                  message: state.message,
                  onRetry: _loadHomework,
                );
              }

              if (state is HomeworkListLoaded) {
                final activeList = state.homeworkList
                    .where((hw) => hw.status == HomeworkStatus.active)
                    .toList();
                final archivedList = state.homeworkList
                    .where((hw) => hw.status == HomeworkStatus.archived)
                    .toList();

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildHomeworkList(activeList, _activeScrollController),
                    _buildHomeworkList(archivedList, _archivedScrollController),
                  ],
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _createHomework(context),
          icon: const Icon(Icons.add),
          label: const Text('New Homework'),
          backgroundColor: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildHomeworkList(
    List<HomeworkModel> homeworkList,
    ScrollController controller,
  ) {
    if (homeworkList.isEmpty) {
      return PremiumEmptyState(
        icon: Icons.assignment_outlined,
        title: 'No Homework Yet',
        subtitle: 'Create your first homework assignment to get started',
        actionLabel: 'Create Homework',
        onAction: () => _createHomework(context),
        iconColor: AppColors.primary,
      );
    }

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: homeworkList.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == homeworkList.length) {
          return Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: ShimmerListItem(),
          );
        }

        final homework = homeworkList[index];
        return StaggeredListAnimation(
          index: index,
          child: HomeworkCard(
            homework: homework,
            onTap: () => _viewHomeworkDetail(homework),
            onEdit: () => _editHomework(homework),
            onArchive: () => _archiveHomework(homework),
            onDelete: () => _deleteHomework(homework),
            onViewSubmissions: () => _viewSubmissions(homework),
          ),
        );
      },
    );
  }

  void _createHomework(BuildContext context) {
    context.push('/homework/create', extra: {
      'teacherId': widget.teacherId,
      'onCreated': _loadHomework,
    });
  }

  void _editHomework(HomeworkModel homework) {
    context.push('/homework/edit', extra: {
      'homework': homework,
      'onUpdated': _loadHomework,
    });
  }

  void _viewHomeworkDetail(HomeworkModel homework) {
    context.push('/homework/detail/${homework.id}');
  }

  void _viewSubmissions(HomeworkModel homework) {
    context.push('/homework/submissions/${homework.id}');
  }

  void _archiveHomework(HomeworkModel homework) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Archive Homework',
      message: 'Are you sure you want to archive "${homework.title}"?',
      confirmLabel: 'Archive',
      icon: Icons.archive_rounded,
      iconColor: AppColors.info,
    );
    
    if (confirmed == true) {
      _cubit.archiveHomework(homework.id);
    }
  }

  void _deleteHomework(HomeworkModel homework) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete Homework',
      message: 'Are you sure you want to delete "${homework.title}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      isDanger: true,
    );
    
    if (confirmed == true) {
      _cubit.deleteHomework(homework.id);
    }
  }
}

