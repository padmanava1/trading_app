import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../domain/order.dart';
import '../domain/order_rules.dart';

/// Presentation helpers mapping trading domain values to copy and colours.
extension OrderSideUi on OrderSide {
  String get label => switch (this) {
    OrderSide.buy => AppStrings.buy,
    OrderSide.sell => AppStrings.sell,
  };

  Color color(BuildContext context) => switch (this) {
    OrderSide.buy => context.palette.profit,
    OrderSide.sell => context.palette.loss,
  };
}

abstract final class OrderMessages {
  static String quantityError(QuantityError error) => switch (error) {
    QuantityError.empty => AppStrings.errorQtyRequired,
    QuantityError.notWholeNumber => AppStrings.errorQtyWhole,
    QuantityError.notPositive => AppStrings.errorQtyPositive,
    QuantityError.tooLarge => AppStrings.errorQtyMax(
      Formatters.quantity(AppConstants.maxOrderQuantity),
    ),
  };

  static String rejection(OrderRejection rejection) => switch (rejection) {
    InsufficientFunds() => AppStrings.errorInsufficientFunds(
      Formatters.money(rejection.shortfall),
    ),
    InsufficientHoldings(held: 0) => AppStrings.errorNoHoldings,
    InsufficientHoldings(:final held) => AppStrings.errorInsufficientHoldings(
      Formatters.quantity(held),
    ),
    InvalidOrderQuantity() => AppStrings.errorQtyPositive,
  };
}
