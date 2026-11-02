import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import 'report_legend_item.dart';

/// Reusable pie chart widget for reports
class ReportPieChartWidget extends StatelessWidget {
  final String title;
  final List<PieChartSection> sections;
  final List<ChartLegend> legends;

  const ReportPieChartWidget({
    super.key,
    required this.title,
    required this.sections,
    required this.legends,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: sections
                      .map((section) => PieChartSectionData(
                            value: section.value,
                            title: section.title,
                            color: section.color,
                            radius: section.radius,
                            titleStyle: TextStyle(
                              fontSize: section.titleFontSize,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ))
                      .toList(),
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: legends
                  .map((legend) => ReportLegendItem(
                        label: legend.label,
                        color: legend.color,
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class PieChartSection {
  final double value;
  final String title;
  final Color color;
  final double radius;
  final double titleFontSize;

  const PieChartSection({
    required this.value,
    required this.title,
    required this.color,
    this.radius = 70,
    this.titleFontSize = 14,
  });
}

class ChartLegend {
  final String label;
  final Color color;

  const ChartLegend({
    required this.label,
    required this.color,
  });
}

