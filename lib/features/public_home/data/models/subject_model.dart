import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Subject model for organizing teachers by subject
class SubjectModel extends Equatable {
  final String id;
  final String nameAr;
  final String nameEn;
  final IconData icon;
  final Color color;
  final int order;

  const SubjectModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.icon,
    required this.color,
    required this.order,
  });

  @override
  List<Object?> get props => [id, nameAr, nameEn, icon, color, order];

  /// Predefined subjects
  static const List<SubjectModel> predefinedSubjects = [
    SubjectModel(
      id: 'math',
      nameAr: 'رياضة',
      nameEn: 'Math',
      icon: Icons.calculate,
      color: Color(0xFF3E6E9E),
      order: 1,
    ),
    SubjectModel(
      id: 'physics',
      nameAr: 'فيزياء',
      nameEn: 'Physics',
      icon: Icons.science,
      color: Color(0xFF3FA0A9),
      order: 2,
    ),
    SubjectModel(
      id: 'chemistry',
      nameAr: 'كيمياء',
      nameEn: 'Chemistry',
      icon: Icons.local_fire_department,
      color: Color(0xFFEF8A38),
      order: 3,
    ),
    SubjectModel(
      id: 'biology',
      nameAr: 'أحياء',
      nameEn: 'Biology',
      icon: Icons.biotech,
      color: Color(0xFF28808A),
      order: 4,
    ),
    SubjectModel(
      id: 'arabic',
      nameAr: 'عربي',
      nameEn: 'Arabic',
      icon: Icons.translate,
      color: Color(0xFF6E5AA8),
      order: 5,
    ),
    SubjectModel(
      id: 'english',
      nameAr: 'E',
      nameEn: 'English',
      icon: Icons.language,
      color: Color(0xFF12305C),
      order: 6,
    ),
    SubjectModel(
      id: 'history',
      nameAr: 'تاريخ',
      nameEn: 'History',
      icon: Icons.public,
      color: Color(0xFF1B6068),
      order: 7,
    ),
    SubjectModel(
      id: 'geography',
      nameAr: 'جغرافيا',
      nameEn: 'Geography',
      icon: Icons.map,
      color: Color(0xFF7FB069),
      order: 8,
    ),
  ];
}
