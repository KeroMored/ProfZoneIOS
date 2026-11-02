// ignore_for_file: constant_identifier_names

enum PaymentMethod {
  CASH,
  INSTAPAY,
  OTHER,
}

extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.CASH:
        return 'كاش';
      case PaymentMethod.INSTAPAY:
        return 'إنستاباي';
      case PaymentMethod.OTHER:
        return 'أخرى';
    }
  }

  String toFirestore() {
    return toString().split('.').last;
  }

  static PaymentMethod fromFirestore(String value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => PaymentMethod.OTHER,
    );
  }
}
