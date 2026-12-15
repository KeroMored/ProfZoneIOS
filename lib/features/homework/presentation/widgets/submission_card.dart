import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:intl/intl.dart';

import '../../data/models/homework_submission_model.dart';
import '../../../../config/theme/app_colors.dart';

class SubmissionCard extends StatelessWidget {
  final HomeworkSubmissionModel submission;
  final VoidCallback? onMarkCompleted;
  final VoidCallback? onReview;

  const SubmissionCard({
    super.key,
    required this.submission,
    this.onMarkCompleted,
    this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        submission.studentName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Code: ${submission.studentCode}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(),
              ],
            ),
            const SizedBox(height: 12),
            _buildTimeline(),
            if (submission.status == SubmissionStatus.reviewed) ...[
              const SizedBox(height: 12),
              _buildReviewSection(),
            ],
            if (submission.status != SubmissionStatus.reviewed) ...[
              const SizedBox(height: 12),
              _buildActionButtons(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    Color backgroundColor;
    Color iconColor;

    switch (submission.status) {
      case SubmissionStatus.pending:
        backgroundColor = Colors.orange[50]!;
        iconColor = Colors.orange;
        break;
      case SubmissionStatus.completed:
        backgroundColor = Colors.blue[50]!;
        iconColor = Colors.blue;
        break;
      case SubmissionStatus.reviewed:
        backgroundColor = Colors.green[50]!;
        iconColor = Colors.green;
        break;
    }

    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.person,
        color: iconColor,
        size: 28,
      ),
    );
  }

  Widget _buildStatusChip() {
    Color backgroundColor;
    Color textColor;
    IconData icon;
    String label;

    switch (submission.status) {
      case SubmissionStatus.pending:
        backgroundColor = Colors.orange[50]!;
        textColor = Colors.orange;
        icon = Icons.pending;
        label = 'Pending';
        break;
      case SubmissionStatus.completed:
        backgroundColor = Colors.blue[50]!;
        textColor = Colors.blue;
        icon = Icons.check_circle;
        label = 'Completed';
        break;
      case SubmissionStatus.reviewed:
        backgroundColor = Colors.green[50]!;
        textColor = Colors.green;
        icon = Icons.verified;
        label = 'Reviewed';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildTimelineItem(
            icon: Icons.access_time,
            label: 'Created',
            time: submission.createdAt,
            color: Colors.grey,
          ),
          if (submission.completedAt != null) ...[
            const SizedBox(height: 8),
            _buildTimelineItem(
              icon: Icons.check_circle,
              label: 'Completed',
              time: submission.completedAt!,
              color: Colors.blue,
            ),
          ],
          if (submission.reviewedAt != null) ...[
            const SizedBox(height: 8),
            _buildTimelineItem(
              icon: Icons.rate_review,
              label: 'Reviewed',
              time: submission.reviewedAt!,
              color: Colors.green,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required IconData icon,
    required String label,
    required DateTime time,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const Spacer(),
        Text(
          DateFormat('MMM d, h:mm a').format(time),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.star, color: Colors.amber, size: 20),
              const SizedBox(width: 8),
              Text(
                'Score: ${submission.score}/100',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (submission.reviewNotes != null &&
              submission.reviewNotes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.note, color: Colors.green[700], size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    submission.reviewNotes!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    if (submission.status == SubmissionStatus.pending) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onMarkCompleted,
          icon: const Icon(Icons.check, color: Colors.white),
          label: const Text(
            'Mark as Completed',
            style: TextStyle(color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    } else if (submission.status == SubmissionStatus.completed) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onReview,
          icon: const Icon(Icons.rate_review, color: Colors.white),
          label: const Text(
            'Review Submission',
            style: TextStyle(color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

