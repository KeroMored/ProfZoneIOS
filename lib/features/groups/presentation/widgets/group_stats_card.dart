import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:intl/intl.dart';

class GroupStatsCard extends StatelessWidget {
  final Map<String, dynamic> statistics;

  const GroupStatsCard({
    super.key,
    required this.statistics,
  });

  @override
  Widget build(BuildContext context) {
    final studentCount = statistics['studentCount'] as int? ?? 0;
    final attendanceRate = statistics['attendanceRate'] as double? ?? 0.0;
    final homeworkCompletionRate =
        statistics['homeworkCompletionRate'] as double? ?? 0.0;
    final totalRevenue = statistics['totalRevenue'] as double? ?? 0.0;
    final pendingPayments = statistics['pendingPayments'] as double? ?? 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    context,
                    Icons.people,
                    '$studentCount',
                    'Students',
                    Colors.blue,
                  ),
                ),
                Container(
                  width: 1,
                  height: 60,
                  color: Colors.grey[300],
                ),
                Expanded(
                  child: _buildStatItem(
                    context,
                    Icons.check_circle,
                    '${attendanceRate.toStringAsFixed(0)}%',
                    'Attendance',
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(color: Colors.grey[300]),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    context,
                    Icons.assignment,
                    '${homeworkCompletionRate.toStringAsFixed(0)}%',
                    'Homework',
                    Colors.orange,
                  ),
                ),
                Container(
                  width: 1,
                  height: 60,
                  color: Colors.grey[300],
                ),
                Expanded(
                  child: _buildStatItem(
                    context,
                    Icons.attach_money,
                    _formatCurrency(totalRevenue),
                    'Revenue',
                    Colors.purple,
                  ),
                ),
              ],
            ),
            if (pendingPayments > 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.red[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pending Payments',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red[700],
                            ),
                          ),
                          Text(
                            _formatCurrency(pendingPayments),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, size: 32, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      symbol: 'EGP ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }
}

