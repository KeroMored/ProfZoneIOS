import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class ExamQuestionModel {
  final String id;
  final String questionText;
  final String? imageUrl; // Optional image for the question
  final List<String> options; // 2-4 options
  final int correctAnswerIndex; // 0-3
  final int orderIndex;

  ExamQuestionModel({
    required this.id,
    required this.questionText,
    this.imageUrl,
    required this.options,
    required this.correctAnswerIndex,
    required this.orderIndex,
  });

  factory ExamQuestionModel.create({
    required String questionText,
    String? imageUrl,
    required List<String> options,
    required int correctAnswerIndex,
    required int orderIndex,
  }) {
    return ExamQuestionModel(
      id: const Uuid().v4(),
      questionText: questionText,
      imageUrl: imageUrl,
      options: options,
      correctAnswerIndex: correctAnswerIndex,
      orderIndex: orderIndex,
    );
  }

  factory ExamQuestionModel.fromJson(Map<String, dynamic> json) {
    return ExamQuestionModel(
      id: json['id'] as String,
      questionText: json['questionText'] as String,
      imageUrl: json['imageUrl'] as String?,
      options: List<String>.from(json['options'] as List),
      correctAnswerIndex: json['correctAnswerIndex'] as int,
      orderIndex: json['orderIndex'] as int,
    );
  }

  factory ExamQuestionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExamQuestionModel.fromJson(data);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'questionText': questionText,
      'imageUrl': imageUrl,
      'options': options,
      'correctAnswerIndex': correctAnswerIndex,
      'orderIndex': orderIndex,
    };
  }

  Map<String, dynamic> toFirestore() => toJson();

  ExamQuestionModel copyWith({
    String? id,
    String? questionText,
    String? imageUrl,
    List<String>? options,
    int? correctAnswerIndex,
    int? orderIndex,
  }) {
    return ExamQuestionModel(
      id: id ?? this.id,
      questionText: questionText ?? this.questionText,
      imageUrl: imageUrl ?? this.imageUrl,
      options: options ?? this.options,
      correctAnswerIndex: correctAnswerIndex ?? this.correctAnswerIndex,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }
}
