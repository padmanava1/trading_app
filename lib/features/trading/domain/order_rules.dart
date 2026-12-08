import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';

/// Why a quantity input is invalid.
enum QuantityError { empty, notWholeNumber, notPositive, tooLarge }

/// Parses free-text quantity input. The ticket accepts any text and reports
/// fractional / negative / zero values as inline errors instead of silently
/// filtering keystrokes.
sealed class QuantityInput {
  const QuantityInput();

  static final RegExp _wholeNumber = RegExp(r'^\+?\d+$');
  static final RegExp _negativeNumber = RegExp(r'^-(\d+\.?\d*|\.\d+)$');

  /// Longest digit string parsed; anything longer is over the max anyway
  /// and would otherwise risk int overflow.
  static const int _maxDigits = 9;

  static QuantityInput parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const InvalidQuantity(QuantityError.empty);
    if (_negativeNumber.hasMatch(text)) {
      return const InvalidQuantity(QuantityError.notPositive);
    }
    if (!_wholeNumber.hasMatch(text)) {
      // "1.5", "abc", "1e3", "1,000" …
      return const InvalidQuantity(QuantityError.notWholeNumber);
    }
    final digits = text.replaceFirst('+', '').replaceFirst(RegExp('^0+'), '');
    if (digits.isEmpty) return const InvalidQuantity(QuantityError.notPositive);
    if (digits.length > _maxDigits) {
      return const InvalidQuantity(QuantityError.tooLarge);
    }
    final value = int.parse(digits);
    if (value > AppConstants.maxOrderQuantity) {
      return const InvalidQuantity(QuantityError.tooLarge);
    }
    return ValidQuantity(value);
  }
}

final class ValidQuantity extends QuantityInput {
  const ValidQuantity(this.value);
  final int value;
}

final class InvalidQuantity extends QuantityInput {
  const InvalidQuantity(this.error);
  final QuantityError error;
}

/// Business-rule rejection of an otherwise well-formed order.
sealed class OrderRejection implements Exception {
  const OrderRejection();
}

final class InsufficientFunds extends OrderRejection {
  const InsufficientFunds({required this.required, required this.available});

  final Money required;
  final Money available;

  Money get shortfall => required - available;
}

final class InsufficientHoldings extends OrderRejection {
  const InsufficientHoldings({required this.held, required this.requested});

  final int held;
  final int requested;
}

final class InvalidOrderQuantity extends OrderRejection {
  const InvalidOrderQuantity(this.quantity);
  final int quantity;
}
