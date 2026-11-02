// ignore_for_file: constant_identifier_names

enum AccessType {
  FREE_FOR_ALL,
  FREE_FOR_ENROLLED,
  PAID_FOR_GUESTS_FREE_FOR_ENROLLED,
  PAID_FOR_ALL,
}

extension AccessTypeExtension on AccessType {
  String get displayName {
    switch (this) {
      case AccessType.FREE_FOR_ALL:
        return 'مجاني للجميع';
      case AccessType.FREE_FOR_ENROLLED:
        return 'مجاني للطلاب المسجلين';
      case AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED:
        return 'مدفوع للزوار، مجاني للطلاب';
      case AccessType.PAID_FOR_ALL:
        return 'مدفوع للجميع';
    }
  }

  bool get requiresGroups {
    // No longer requires selecting specific groups
    // FREE_FOR_ENROLLED and PAID_FOR_GUESTS_FREE_FOR_ENROLLED will automatically
    // apply to all students enrolled in ANY of the teacher's groups
    return false;
  }

  bool get requiresPrice {
    return this == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED ||
        this == AccessType.PAID_FOR_ALL;
  }

  bool get isPaid {
    return this == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED ||
        this == AccessType.PAID_FOR_ALL;
  }

  String toFirestore() {
    return toString().split('.').last;
  }

  static AccessType fromFirestore(String value) {
    return AccessType.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => AccessType.FREE_FOR_ALL,
    );
  }
}
