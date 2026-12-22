// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/cards/premium_card.dart';
import '../../../../shared/widgets/dialogs/premium_dialog.dart';
import '../../../../shared/widgets/states/premium_empty_state.dart';
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';
import '../widgets/add_teacher_dialog.dart';
import '../widgets/edit_teacher_dialog.dart';
import 'fcm_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AdminCubit>()..loadTeachers(),
      child: const _AdminDashboardContent(),
    );
  }
}

class _AdminDashboardContent extends StatelessWidget {
  const _AdminDashboardContent();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        final shouldPop = await _showExitConfirmationDialog(context);
        if (shouldPop == true) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
          appBar: AppBar(
            title: const Text('لوحة تحكم الأدمن'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => PremiumDialog(
                      title: 'تسجيل الخروج',
                      subtitle: 'هل تريد تسجيل الخروج من الحساب؟',
                      icon: Icons.warning,
                      iconColor: AppColors.warning,
                      primaryButtonLabel: 'تسجيل الخروج',
                      secondaryButtonLabel: 'إلغاء',
                      onPrimaryPressed: () {
                        Navigator.of(context).pop();
                        context.read<AuthCubit>().signOut();
                        context.go('/login');
                      },
                      onSecondaryPressed: () {
                        Navigator.of(context).pop();
                      },
                    ),
                  );
                },
              ),
            ],
          ),
          body: BlocConsumer<AdminCubit, AdminState>(
            listener: (context, state) {
              if (state is AdminError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.error,
                  ),
                );
              } else if (state is AdminTeacherCreated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم إضافة المدرس بنجاح'),
                    backgroundColor: AppColors.success,
                  ),
                );
              } else if (state is AdminTeacherUpdated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم تحديث بيانات المدرس بنجاح'),
                    backgroundColor: AppColors.success,
                  ),
                );
              } else if (state is AdminTeacherDeleted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم حذف المدرس بنجاح'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            builder: (context, state) {
              if (state is AdminLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is AdminError) {
                return PremiumErrorState(
                  title: 'خطأ',
                  message: state.message,
                  onRetry: () {
                    context.read<AdminCubit>().loadTeachers();
                  },
                );
              }

              if (state is AdminTeachersLoaded) {
                final teachers = state.teachers;

                if (teachers.isEmpty) {
                  return PremiumEmptyState(
                  icon: Icons.people_outline,
                  title: 'لا يوجد مدرسين',
                  subtitle: 'ابدأ بإضافة مدرس جديد',
                  actionLabel: 'إضافة مدرس',
                  onAction: () {
                    _showAddTeacherDialog(context);
                  },
                );
              }

              return Column(
                children: [
                  // FCM Management Button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FcmManagementScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                      icon: const Icon(Icons.cloud_sync),
                      label: const Text('إدارة إشعارات FCM'),
                    ),
                  ),
                  
                  // Stats Card
                  Container(
                    margin: const EdgeInsets.all(AppSpacing.md),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary,
                          AppColors.primary.withOpacity(0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          context,
                          'إجمالي المدرسين',
                          teachers.length.toString(),
                          Icons.people,
                        ),
                        _buildStatItem(
                          context,
                          'نشط',
                          teachers.where((t) => t.isActive).length.toString(),
                          Icons.check_circle,
                        ),
                        _buildStatItem(
                          context,
                          'غير نشط',
                          teachers.where((t) => !t.isActive).length.toString(),
                          Icons.cancel,
                        ),
                      ],
                    ),
                  ),

                  // Teachers List
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: teachers.length,
                      itemBuilder: (context, index) {
                        final teacher = teachers[index];

                        return PremiumCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: teacher.isActive
                                        ? AppColors.success.withOpacity(0.1)
                                        : AppColors.error.withOpacity(0.1),
                                    child: Icon(
                                      Icons.person,
                                      color: teacher.isActive
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          teacher.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          teacher.email,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert),
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showEditTeacherDialog(context, teacher);
                                      } else if (value == 'toggle') {
                                        context.read<AdminCubit>().updateTeacherStatus(
                                              teacher.id,
                                              !teacher.isActive,
                                            );
                                      } else if (value == 'delete') {
                                        _showDeleteConfirmation(context, teacher.id);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit, size: 20, color: AppColors.primary),
                                            SizedBox(width: AppSpacing.sm),
                                            Text('تعديل', style: TextStyle(color: AppColors.primary)),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'toggle',
                                        child: Row(
                                          children: [
                                            Icon(
                                              teacher.isActive
                                                  ? Icons.block
                                                  : Icons.check_circle,
                                              size: 20,
                                            ),
                                            const SizedBox(width: AppSpacing.sm),
                                            Text(
                                              teacher.isActive ? 'تعطيل' : 'تفعيل',
                                            ),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete, size: 20, color: AppColors.error),
                                            SizedBox(width: AppSpacing.sm),
                                            Text('حذف', style: TextStyle(color: AppColors.error)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  Icon(
                                    Icons.phone,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    teacher.phoneNumber?.isEmpty ?? true
                                        ? 'لا يوجد رقم'
                                        : teacher.phoneNumber!,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: teacher.isActive
                                          ? AppColors.success.withOpacity(0.1)
                                          : AppColors.error.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(AppRadius.sm),
                                    ),
                                    child: Text(
                                      teacher.isActive ? 'نشط' : 'غير نشط',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: teacher.isActive
                                                ? AppColors.success
                                                : AppColors.error,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            _showAddTeacherDialog(context);
          },
          icon: const Icon(Icons.add),
          label: const Text('إضافة مدرس'),
          backgroundColor: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 32),
        const SizedBox(height: AppSpacing.sm),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withOpacity(0.9),
              ),
        ),
      ],
    );
  }

  void _showAddTeacherDialog(BuildContext context) {
    // Get admin ID directly from Firebase Auth
    final currentUser = FirebaseAuth.instance.currentUser;
    
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطأ: يجب تسجيل الدخول أولاً'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    
    final adminId = currentUser.uid;
    final adminCubit = context.read<AdminCubit>();
    
    showDialog(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: adminCubit,
        child: AddTeacherDialog(adminId: adminId),
      ),
    ).then((result) {
      if (result == true) {
        // Teacher was added successfully, reload the list
        adminCubit.loadTeachers();
      }
    });
  }

  void _showEditTeacherDialog(BuildContext context, teacher) {
    final adminCubit = context.read<AdminCubit>();
    
    showDialog(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: adminCubit,
        child: EditTeacherDialog(teacher: teacher),
      ),
    ).then((result) {
      if (result == true) {
        // Teacher was updated successfully, reload the list
        adminCubit.loadTeachers();
      }
    });
  }

  void _showDeleteConfirmation(BuildContext context, String teacherId) {
    showDialog(
      context: context,
      builder: (_) => PremiumDialog(
        title: 'حذف المدرس',
        subtitle: 'هل أنت متأكد من حذف هذا المدرس؟ لا يمكن التراجع عن هذا الإجراء.',
        icon: Icons.delete_forever,
        iconColor: AppColors.error,
        primaryButtonLabel: 'حذف',
        secondaryButtonLabel: 'إلغاء',
        onPrimaryPressed: () {
          Navigator.of(context).pop();
          context.read<AdminCubit>().deleteTeacher(teacherId);
        },
        onSecondaryPressed: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<bool?> _showExitConfirmationDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'تأكيد الخروج',
          textAlign: TextAlign.right,
        ),
        content: const Text(
          'هل تريد الخروج من التطبيق؟',
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
  }
}

