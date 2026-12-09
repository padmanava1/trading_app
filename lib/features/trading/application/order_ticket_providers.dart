import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../market/application/market_providers.dart';
import '../../market/domain/exchange.dart';
import '../../market/domain/quote.dart';
import '../domain/order.dart';
import '../domain/order_rules.dart';
import 'account_notifier.dart';

/// Identifies one open ticket. Records have value equality, so they work as
/// family keys.
typedef TicketArgs = ({
  String symbol,
  OrderSide initialSide,
  Exchange initialExchange,
});

/// User input on the ticket.
@immutable
final class OrderDraft {
  const OrderDraft({
    required this.side,
    required this.quantityText,
    this.exchange = Exchange.nse,
    this.isSubmitting = false,
  });

  static const String defaultQuantity = '1';

  final OrderSide side;
  final String quantityText;
  final Exchange exchange;
  final bool isSubmitting;

  QuantityInput get quantity => QuantityInput.parse(quantityText);

  OrderDraft copyWith({
    OrderSide? side,
    String? quantityText,
    Exchange? exchange,
    bool? isSubmitting,
  }) {
    return OrderDraft(
      side: side ?? this.side,
      quantityText: quantityText ?? this.quantityText,
      exchange: exchange ?? this.exchange,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OrderDraft &&
      other.side == side &&
      other.quantityText == quantityText &&
      other.exchange == exchange &&
      other.isSubmitting == isSubmitting;

  @override
  int get hashCode => Object.hash(side, quantityText, exchange, isSubmitting);
}

final orderDraftProvider = NotifierProvider.autoDispose
    .family<OrderDraftNotifier, OrderDraft, TicketArgs>(OrderDraftNotifier.new);

class OrderDraftNotifier extends Notifier<OrderDraft> {
  OrderDraftNotifier(this.args);

  final TicketArgs args;

  @override
  OrderDraft build() => OrderDraft(
    side: args.initialSide,
    quantityText: OrderDraft.defaultQuantity,
    exchange: args.initialExchange,
  );

  void setSide(OrderSide side) => state = state.copyWith(side: side);

  void setExchange(Exchange exchange) =>
      state = state.copyWith(exchange: exchange);

  void setQuantityText(String text) =>
      state = state.copyWith(quantityText: text);

  /// Submits the draft. Returns `null` if a submission is already in flight
  /// or the quantity is invalid (the UI disables submit in that case anyway).
  /// Rethrows execution / persistence failures for the UI to report.
  Future<Order?> submit() async {
    final quantity = state.quantity;
    if (state.isSubmitting || quantity is! ValidQuantity) return null;
    state = state.copyWith(isSubmitting: true);
    try {
      return await ref
          .read(accountProvider.notifier)
          .placeMarketOrder(
            symbol: args.symbol,
            side: state.side,
            quantity: quantity.value,
            exchange: state.exchange,
          );
    } finally {
      if (ref.mounted) state = state.copyWith(isSubmitting: false);
    }
  }
}

/// Everything the ticket renders, recomputed live as the LTP ticks, the
/// draft changes, or the account changes.
@immutable
final class OrderPreview {
  const OrderPreview({
    required this.quote,
    required this.side,
    required this.exchange,
    required this.quantity,
    required this.availableCash,
    required this.heldQuantity,
    required this.rejection,
    required this.isSubmitting,
  });

  /// Live quote on the selected [exchange].
  final Quote quote;
  final OrderSide side;
  final Exchange exchange;
  final QuantityInput quantity;
  final Money availableCash;
  final int heldQuantity;

  /// Funds / holdings problem with the current input, if any.
  final OrderRejection? rejection;
  final bool isSubmitting;

  QuantityError? get quantityError => switch (quantity) {
    InvalidQuantity(:final error) => error,
    ValidQuantity() => null,
  };

  /// Projected value: quantity × current LTP. Null while quantity is invalid.
  Money? get orderValue => switch (quantity) {
    ValidQuantity(:final value) => quote.ltp * value,
    InvalidQuantity() => null,
  };

  bool get canSubmit =>
      quantity is ValidQuantity && rejection == null && !isSubmitting;
}

final orderPreviewProvider = Provider.autoDispose
    .family<OrderPreview, TicketArgs>((ref, args) {
      final draft = ref.watch(orderDraftProvider(args));
      final quote = ref.watch(
        exchangeQuoteProvider((args.symbol, draft.exchange)),
      );
      final account = ref.watch(accountProvider);
      final quantity = draft.quantity;

      return OrderPreview(
        quote: quote,
        side: draft.side,
        exchange: draft.exchange,
        quantity: quantity,
        availableCash: account.cash,
        heldQuantity: account.heldQuantity(args.symbol),
        isSubmitting: draft.isSubmitting,
        rejection: switch (quantity) {
          ValidQuantity(:final value) => account.check(
            symbol: args.symbol,
            side: draft.side,
            quantity: value,
            price: quote.ltp,
          ),
          InvalidQuantity() => null,
        },
      );
    });
