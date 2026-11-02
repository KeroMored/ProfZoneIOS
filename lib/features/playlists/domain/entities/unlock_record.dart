import 'package:equatable/equatable.dart';
import '../../data/models/payment_method.dart';

/// Domain entity representing an unlock record
/// 
/// This entity represents a record granting a student access to a paid playlist.
/// It tracks the unlock transaction including payment method and optional notes.
class UnlockRecord extends Equatable {
  /// Unique identifier for the unlock record
  final String id;

  /// ID of the teacher who owns the playlist
  final String teacherId;

  /// ID of the playlist being unlocked
  final String playlistId;

  /// ID of the student receiving access
  final String studentId;

  /// Timestamp when the playlist was unlocked
  final DateTime unlockedAt;

  /// Method of payment used (CASH, INSTAPAY, OTHER)
  final PaymentMethod paymentMethod;

  /// Optional notes about the unlock/payment
  final String? notes;

  const UnlockRecord({
    required this.id,
    required this.teacherId,
    required this.playlistId,
    required this.studentId,
    required this.unlockedAt,
    required this.paymentMethod,
    this.notes,
  });

  @override
  List<Object?> get props => [
        id,
        teacherId,
        playlistId,
        studentId,
        unlockedAt,
        paymentMethod,
        notes,
      ];
}
