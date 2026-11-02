import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/feedback/success_animation.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerListItem;
import '../../../../shared/widgets/states/premium_empty_state.dart';
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../data/models/student_model.dart';
import '../cubit/students_cubit.dart';
import '../cubit/students_state.dart';
import '../widgets/student_list_item.dart';
import '../widgets/students_filter_bar.dart';
import '../widgets/students_search_bar.dart';

class StudentsListScreen extends StatefulWidget {
  final String teacherId;

  const StudentsListScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final _scrollController = ScrollController();
  String? _searchQuery;
  StudentStatus? _statusFilter;
  String? _gradeFilter;

  @override
  void initState() {
    super.initState();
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
      final cubit = context.read<StudentsCubit>();
      cubit.loadMoreStudents(widget.teacherId);
    }
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query.isEmpty ? null : query;
    });
    context.read<StudentsCubit>().loadStudents(
          teacherId: widget.teacherId,
          searchQuery: _searchQuery,
          statusFilter: _statusFilter,
          gradeFilter: _gradeFilter,
        );
  }

  void _onFilter({StudentStatus? status, String? grade}) {
    setState(() {
      _statusFilter = status;
      _gradeFilter = grade;
    });
    context.read<StudentsCubit>().loadStudents(
          teacherId: widget.teacherId,
          searchQuery: _searchQuery,
          statusFilter: _statusFilter,
          gradeFilter: _gradeFilter,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          getIt<StudentsCubit>()..loadStudents(teacherId: widget.teacherId),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          title: Text(
            'Students',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
          ),
          actions: [
            IconButton(
              onPressed: () {
                // Import students
              },
              icon: const Icon(Icons.upload_file, color: AppColors.primary),
            ),
            IconButton(
              onPressed: () {
                // Export students
              },
              icon: const Icon(Icons.download, color: AppColors.primary),
            ),
          ],
        ),
        body: Column(
          children: [
            StudentsSearchBar(onSearch: _onSearch),
            StudentsFilterBar(
              currentStatus: _statusFilter,
              currentGrade: _gradeFilter,
              onFilter: _onFilter,
            ),
            Expanded(
              child: BlocConsumer<StudentsCubit, StudentsState>(
                listener: (context, state) {
                  if (state is StudentOperationError) {
                    ErrorSnackBar.show(context, state.message);
                  }
                  if (state is StudentDeleted) {
                    SuccessSnackBar.show(
                      context,
                      'Student removed successfully',
                    );
                    context.read<StudentsCubit>().refresh(widget.teacherId);
                  }
                },
                builder: (context, state) {
                  if (state is StudentsLoading) {
                    return ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: 6,
                      itemBuilder: (context, index) => ShimmerListItem(),
                    );
                  }

                  if (state is StudentsError) {
                    return PremiumErrorState(
                      message: state.message,
                      onRetry: () => context
                          .read<StudentsCubit>()
                          .refresh(widget.teacherId),
                    );
                  }

                  if (state is StudentsLoaded ||
                      state is StudentsLoadingMore) {
                    final students = state is StudentsLoaded
                        ? state.students
                        : (state as StudentsLoadingMore).currentStudents;

                    if (students.isEmpty) {
                      return EmptyStates.noStudents(
                        onAction: () => context.push('/students/add'),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async {
                        await context
                            .read<StudentsCubit>()
                            .refresh(widget.teacherId);
                      },
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: students.length +
                            (state is StudentsLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == students.length) {
                            return Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: ShimmerListItem(),
                            );
                          }

                          return StudentListItem(
                            student: students[index],
                            onTap: () {
                              context.push(
                                '/students/${students[index].id}',
                                extra: students[index],
                              );
                            },
                            onEdit: () {
                              context.push(
                                '/students/${students[index].id}/edit',
                                extra: students[index],
                              );
                            },
                            onDelete: () {
                              _showDeleteDialog(context, students[index]);
                            },
                          );
                        },
                      ),
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            context.push('/students/add');
          },
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'Add Student',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, StudentModel student) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Student'),
        content: Text(
          'Are you sure you want to remove ${student.name} from your list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<StudentsCubit>().unlinkStudent(
                    teacherId: widget.teacherId,
                    studentId: student.id,
                  );
            },
            child: const Text(
              'Remove',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

