import 'package:flutter/material.dart';

import '../../../../core/utils/responsive_helper.dart';
import '../../data/models/group_model.dart';

class TodaySessionCard extends StatelessWidget {
  final GroupModel group;
  final VoidCallback onTap;

  const TodaySessionCard({
    super.key,
    required this.group,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: context.h(2)),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(5)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(context.w(5)),
          border: Border.all(
            color: Colors.grey.shade200,
            width: context.w(0.375),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: context.w(2.5),
              offset: Offset(0, context.h(0.5)),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.w(5)),
          child: Padding(
            padding: EdgeInsets.all(context.w(5)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  children: [
                    // Icon Container
                    Container(
                      width: context.w(12),
                      height: context.w(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).primaryColor,
                            Theme.of(context).primaryColor.withValues(alpha: 0.7),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(context.w(3.5)),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                            blurRadius: context.w(2),
                            offset: Offset(0, context.h(0.5)),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: context.icon(6),
                      ),
                    ),
                    SizedBox(width: context.w(4)),
                    // Title & Grade
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            style: TextStyle(
                              fontSize: context.f(4.5),
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Description (if exists)
                if (group.description != null && group.description!.isNotEmpty) ...[
                  SizedBox(height: context.h(2)),
                  Container(
                    padding: EdgeInsets.all(context.w(3)),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(context.w(3)),
                      border: Border.all(
                        color: Colors.grey.shade200,
                        width: context.w(0.25),
                      ),
                    ),
                    child: Text(
                      group.description!,
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: context.f(3.5),
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],

                SizedBox(height: context.h(2)),

                // Divider
                Container(
                  height: context.h(0.125),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.grey.shade200,
                        Colors.grey.shade100,
                        Colors.grey.shade200,
                      ],
                    ),
                  ),
                ),

                SizedBox(height: context.h(2)),

                // Bottom Info Row
                Row(
                  children: [
                    // Day Info
                    Expanded(
                      child: _buildInfoChip(
                        context,
                        icon: Icons.calendar_today_rounded,
                        label: group.dayOfWeek,
                        color: const Color(0xFF4A90E2),
                      ),
                    ),
                    SizedBox(width: context.w(3)),
                    // Time Info
                    Expanded(
                      child: _buildInfoChip(
                        context,
                        icon: Icons.access_time_rounded,
                        label: group.time,
                        color: const Color.fromARGB(255, 243, 88, 22),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(3), vertical: context.h(1.25)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(context.w(2.5)),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: context.w(0.25),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: context.icon(4.5),
            color: Colors.black,
          ),
          SizedBox(width: context.w(1.5)),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.f(3.25),
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}