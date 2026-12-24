import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/inputs/premium_text_field.dart';
import '../../../groups/data/models/group_model.dart';
import '../../../groups/presentation/cubit/groups_cubit.dart';
import '../../../groups/presentation/cubit/groups_state.dart';
import '../cubit/live_streaming_cubit.dart';

class CreateLiveScreen extends StatefulWidget {
  const CreateLiveScreen({super.key});

  @override
  State<CreateLiveScreen> createState() => _CreateLiveScreenState();
}

class _CreateLiveScreenState extends State<CreateLiveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _scheduledAt;
  List<String> _selectedGroupIds = []; // Selected groups
  bool _groupsLoaded = false; // Track if groups loaded

  @override
  void initState() {
    super.initState();
    // Load groups when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final teacherId = FirebaseAuth.instance.currentUser?.uid;
      if (teacherId != null && !_groupsLoaded) {
        context.read<GroupsCubit>().loadGroups(teacherId: teacherId);
        _groupsLoaded = true;
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: context.h(2),
        left: context.w(4),
        right: context.w(4),
        bottom: MediaQuery.of(context).viewInsets.bottom + context.h(2),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Handle bar
            Center(
              child: Container(
                width: context.w(15),
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            SizedBox(height: context.h(2)),

            // Title
            Text(
              'إنشاء Live جديد',
              style: TextStyle(
                fontSize: context.sp(20),
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.h(3)),

            // Title field
            PremiumTextField(
              controller: _titleController,
              label: 'عنوان الـ Live',
              hint: 'مثال: شرح الباب الأول - فيزياء',
              prefixIcon: Icons.title,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'من فضلك أدخل عنوان الـ Live';
                }
                return null;
              },
            ),
            SizedBox(height: context.h(2)),

            // Description field
            PremiumTextField(
              controller: _descriptionController,
              label: 'الوصف (اختياري)',
              hint: 'وصف مختصر عن محتوى الـ Live',
              prefixIcon: Icons.description,
              maxLines: 3,
            ),
            SizedBox(height: context.h(2)),

            // Select Groups Section (inline)
            Text(
              'المجموعات المسموح لها',
              style: TextStyle(
                fontSize: context.sp(14),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.h(1)),
            
            // Groups List
            BlocBuilder<GroupsCubit, GroupsState>(
              builder: (context, state) {
                if (state is GroupsLoading) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (state is! GroupsLoaded) {
                  return Container(
                    padding: EdgeInsets.all(context.w(4)),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'لا توجد مجموعات متاحة',
                      style: TextStyle(
                        fontSize: context.sp(14),
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final groups = state.groups
                    .where((g) => g.isActive && !g.isArchived)
                    .toList();

                if (groups.isEmpty) {
                  return Container(
                    padding: EdgeInsets.all(context.w(4)),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'لا توجد مجموعات متاحة',
                      style: TextStyle(
                        fontSize: context.sp(14),
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return Container(
                  constraints: BoxConstraints(
                    maxHeight: context.h(25), // Max height for scrollable list
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: groups.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[300]),
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      final isSelected = _selectedGroupIds.contains(group.id);

                      return CheckboxListTile(
                        value: isSelected,
                        onChanged: (selected) {
                          setState(() {
                            if (selected == true) {
                              _selectedGroupIds.add(group.id);
                            } else {
                              _selectedGroupIds.remove(group.id);
                            }
                          });
                        },
                        title: Text(
                          group.name,
                          style: TextStyle(
                            fontSize: context.sp(14),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          '${group.studentCount} طالب • ${group.grade}',
                          style: TextStyle(
                            fontSize: context.sp(12),
                            color: Colors.grey[600],
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.primary,
                      );
                    },
                  ),
                );
              },
            ),
            SizedBox(height: context.h(2)),

            // Schedule date/time
            InkWell(
              onTap: _pickScheduleTime,
              child: Container(
                padding: EdgeInsets.all(context.w(4)),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: context.w(3)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الموعد',
                            style: TextStyle(
                              fontSize: context.sp(12),
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            _scheduledAt != null
                                ? _formatDateTime(_scheduledAt!)
                                : 'الآن (ابدأ فوراً)',
                            style: TextStyle(
                              fontSize: context.sp(14),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_scheduledAt != null)
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () {
                          setState(() {
                            _scheduledAt = null;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: context.h(3)),

            // Create button
            BlocConsumer<LiveStreamingCubit, LiveStreamingState>(
              listener: (context, state) {
                if (state.error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.error!),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                if (state.message != null) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message!)),
                  );
                }
              },
              builder: (context, state) {
                return ElevatedButton(
                  onPressed: state.isLoading ? null : _createLive,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: context.h(2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: state.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'إنشاء الـ Live',
                          style: TextStyle(
                            fontSize: context.sp(16),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                );
              },
            ),
          ], // Column children
        ), // SingleChildScrollView child Column
      ), // Form child SingleChildScrollView
    ), // Form
    ); // Container
  }

  Future<void> _pickScheduleTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: AppColors.primary,
              ),
            ),
            child: child!,
          );
        },
      );

      if (time != null && mounted) {
        setState(() {
          _scheduledAt = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.inDays == 0) {
      return 'اليوم الساعة ${_formatTime(dateTime)}';
    } else if (difference.inDays == 1) {
      return 'غداً الساعة ${_formatTime(dateTime)}';
    } else {
      return '${dateTime.day}/${dateTime.month} الساعة ${_formatTime(dateTime)}';
    }
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'م' : 'ص';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  Future<void> _createLive() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedGroupIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('من فضلك اختر مجموعة واحدة على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await context.read<LiveStreamingCubit>().createLiveSession(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          scheduledAt: _scheduledAt,
          groupIds: _selectedGroupIds,
        );
  }
}

