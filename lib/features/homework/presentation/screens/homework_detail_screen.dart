// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerCard;
import '../../data/models/homework_model.dart';
import '../cubit/homework_cubit.dart';
import '../cubit/homework_state.dart';

class HomeworkDetailScreen extends StatefulWidget {
  final String homeworkId;

  const HomeworkDetailScreen({
    super.key,
    required this.homeworkId,
  });

  @override
  State<HomeworkDetailScreen> createState() => _HomeworkDetailScreenState();
}

class _HomeworkDetailScreenState extends State<HomeworkDetailScreen> {
  final _cubit = getIt<HomeworkCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadHomeworkById(widget.homeworkId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            'Homework Details',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            PopupMenuButton<String>(
              iconSize: context.isMobile ? context.icon(6) : context.icon(5),
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    _editHomework();
                    break;
                  case 'archive':
                    _archiveHomework();
                    break;
                  case 'delete':
                    _deleteHomework();
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'archive',
                  child: Row(
                    children: [
                      Icon(Icons.archive, size: 20),
                      SizedBox(width: 8),
                      Text('Archive'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: BlocConsumer<HomeworkCubit, HomeworkState>(
          listener: (context, state) {
            if (state is HomeworkError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is HomeworkDeleted || state is HomeworkArchived) {
              context.pop();
            }
          },
          builder: (context, state) {
            if (state is HomeworkLoading) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(
                    4,
                    (index) => Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: ShimmerCard(),
                    ),
                  ),
                ),
              );
            }

            if (state is HomeworkDetailLoaded) {
              return _buildHomeworkDetail(state.homework);
            }

            return const Center(child: Text('Failed to load homework'));
          },
        ),
      ),
    );
  }

  Widget _buildHomeworkDetail(HomeworkModel homework) {
    final daysUntilDeadline = homework.deadline.difference(DateTime.now()).inDays;
    final isOverdue = daysUntilDeadline < 0;
    final isDueSoon = daysUntilDeadline >= 0 && daysUntilDeadline <= 3;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderSection(homework, isOverdue, isDueSoon),
          _buildDescriptionSection(homework),
          _buildDeadlineSection(homework, isOverdue, isDueSoon),
          if (homework.attachments.isNotEmpty)
            _buildAttachmentsSection(homework),
          _buildAssignmentInfoSection(homework),
          if (homework.totalAssigned > 0)
            _buildStatisticsSection(homework),
          _buildActionButtons(homework),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeaderSection(
    HomeworkModel homework,
    bool isOverdue,
    bool isDueSoon,
  ) {
    Color statusColor;
    if (isOverdue) {
      statusColor = Colors.red;
    } else if (isDueSoon) {
      statusColor = Colors.orange;
    } else {
      statusColor = Colors.green;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.book,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withOpacity(0.5),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            homework.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'By ${homework.teacherName}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(HomeworkModel homework) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            homework.description,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[800],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlineSection(
    HomeworkModel homework,
    bool isOverdue,
    bool isDueSoon,
  ) {
    Color deadlineColor;
    String deadlineText;

    if (isOverdue) {
      deadlineColor = Colors.red;
      final daysOverdue = DateTime.now().difference(homework.deadline).inDays;
      deadlineText = 'Overdue by $daysOverdue days';
    } else if (isDueSoon) {
      deadlineColor = Colors.orange;
      final daysRemaining = homework.deadline.difference(DateTime.now()).inDays;
      if (daysRemaining == 0) {
        deadlineText = 'Due today';
      } else {
        deadlineText = 'Due in $daysRemaining days';
      }
    } else {
      deadlineColor = Colors.green;
      final daysRemaining = homework.deadline.difference(DateTime.now()).inDays;
      deadlineText = 'Due in $daysRemaining days';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: deadlineColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: deadlineColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: deadlineColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.calendar_today,
              color: deadlineColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deadlineText,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: deadlineColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('EEEE, MMM d, y - h:mm a').format(homework.deadline),
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentsSection(HomeworkModel homework) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.attach_file, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Attachments (${homework.attachments.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...homework.attachments.map((attachment) {
            final isImage = attachment.type == 'image';
            return InkWell(
              onTap: () => _openAttachment(attachment.url),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isImage ? Colors.blue[50] : Colors.red[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isImage ? Icons.image : Icons.picture_as_pdf,
                        color: isImage ? Colors.blue : Colors.red,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            attachment.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatFileSize(attachment.size),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.open_in_new, size: 20, color: AppColors.textSecondary),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAssignmentInfoSection(HomeworkModel homework) {
    IconData icon;
    String label;
    Color color;

    switch (homework.assignmentType) {
      case HomeworkAssignmentType.singleStudent:
        icon = Icons.person;
        label = 'Single Student';
        color = Colors.purple;
        break;
      case HomeworkAssignmentType.multipleStudents:
        icon = Icons.people;
        label = 'Multiple Students';
        color = Colors.indigo;
        break;
      case HomeworkAssignmentType.singleGroup:
        icon = Icons.group;
        label = 'Single Group';
        color = Colors.blue;
        break;
      case HomeworkAssignmentType.multipleGroups:
        icon = Icons.groups;
        label = 'Multiple Groups';
        color = Colors.cyan;
        break;
      case HomeworkAssignmentType.entireGrade:
        icon = Icons.school;
        label = 'Grade ${homework.grade}';
        color = Colors.teal;
        break;
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assigned To',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsSection(HomeworkModel homework) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Statistics',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Assigned',
                homework.totalAssigned.toString(),
                Colors.blue,
                Icons.people,
              ),
              Container(
                width: 1,
                height: 50,
                color: Colors.grey[300],
              ),
              _buildStatItem(
                'Completed',
                homework.completedCount.toString(),
                Colors.green,
                Icons.check_circle,
              ),
              Container(
                width: 1,
                height: 50,
                color: Colors.grey[300],
              ),
              _buildStatItem(
                'Pending',
                homework.pendingCount.toString(),
                Colors.orange,
                Icons.pending,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: homework.totalAssigned > 0
                  ? homework.completedCount / homework.totalAssigned
                  : 0,
              minHeight: 8,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${homework.totalAssigned > 0 ? ((homework.completedCount / homework.totalAssigned) * 100).toStringAsFixed(0) : 0}% Completion Rate',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(HomeworkModel homework) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                context.push('/homework/submissions/${homework.id}');
              },
              icon: const Icon(Icons.list_alt, color: Colors.white),
              label: const Text(
                'View Submissions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _editHomework,
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _archiveHomework,
                  icon: const Icon(Icons.archive),
                  label: const Text('Archive'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _editHomework() {
    // Navigate to edit screen
    context.push('/homework/edit');
  }

  void _archiveHomework() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Homework'),
        content: const Text('Are you sure you want to archive this homework?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _cubit.archiveHomework(widget.homeworkId);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _deleteHomework() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Homework'),
        content: const Text(
          'Are you sure you want to delete this homework? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _cubit.deleteHomework(widget.homeworkId);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAttachment(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

