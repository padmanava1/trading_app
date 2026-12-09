import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/flash_on_change.dart';
import '../../../core/widgets/info_row.dart';
import '../../../core/widgets/price_change_text.dart';
import '../../../core/widgets/primary_button.dart';
import '../../market/data/stock_catalog.dart';
import '../../market/domain/exchange.dart';
import '../../market/presentation/widgets/exchange_toggle.dart';
import '../../market/presentation/widgets/price_chart.dart';
import '../application/account_notifier.dart';
import '../application/order_ticket_providers.dart';
import '../domain/order.dart';
import '../domain/order_rules.dart';
import 'order_ui.dart';

/// Market Buy/Sell ticket for one stock.
///
/// Each section watches only the slice of [orderPreviewProvider] it renders,
/// so an LTP tick repaints the price, value and validation — not the input.
class OrderTicketScreen extends ConsumerStatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.symbol,
    required this.initialSide,
    this.initialExchange = Exchange.nse,
    this.showOverviewLink = true,
  });

  final String symbol;
  final OrderSide initialSide;
  final Exchange initialExchange;

  /// Shows an app-bar link to the stock page (hidden when the ticket was
  /// opened from it, where Back already returns there).
  final bool showOverviewLink;

  @override
  ConsumerState<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends ConsumerState<OrderTicketScreen> {
  late final TicketArgs _args = (
    symbol: widget.symbol,
    initialSide: widget.initialSide,
    initialExchange: widget.initialExchange,
  );
  late final TextEditingController _quantity = TextEditingController(
    text: OrderDraft.defaultQuantity,
  );

  OrderDraftNotifier get _draft => ref.read(orderDraftProvider(_args).notifier);

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final current = QuantityInput.parse(_quantity.text);
    final next = current is ValidQuantity
        ? math.max(1, current.value + delta)
        : 1;
    final text = '$next';
    _quantity.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _draft.setQuantityText(text);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final order = await _draft.submit();
      if (order == null || !mounted) return;
      context.pushReplacement(AppRoutes.confirmation(order.id));
    } on OrderRejection catch (rejection) {
      // The price moved between render and submit and the order no longer fits.
      messenger.showSnackBar(
        SnackBar(content: Text(OrderMessages.rejection(rejection))),
      );
    } on OrderPersistenceException {
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.errorOrderFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = StockCatalog.bySymbol(widget.symbol)!;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stock.symbol),
            Text(stock.name, style: textTheme.bodySmall),
          ],
        ),
        actions: [
          if (widget.showOverviewLink)
            IconButton(
              tooltip: AppStrings.overview,
              icon: const Icon(Icons.insights_rounded),
              onPressed: () => context.push(
                AppRoutes.stock(
                  widget.symbol,
                  exchange: ref.read(orderDraftProvider(_args)).exchange,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      _PriceHeader(args: _args),
                      const SizedBox(height: AppSpacing.lg),
                      _TicketChart(args: _args),
                      const SizedBox(height: AppSpacing.xl),
                      _SideSelector(args: _args),
                      const SizedBox(height: AppSpacing.xl),
                      _QuantityField(
                        args: _args,
                        controller: _quantity,
                        onChanged: _draft.setQuantityText,
                        onStep: _step,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _OrderSummary(args: _args),
                      _RejectionBanner(args: _args),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppStrings.marketOrderNote,
                        style: textTheme.bodySmall!.copyWith(
                          color: context.palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                _SubmitBar(args: _args, onSubmit: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceHeader extends ConsumerWidget {
  const _PriceHeader({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(orderPreviewProvider(args).select((p) => p.quote));
    final exchange = ref.watch(
      orderDraftProvider(args).select((d) => d.exchange),
    );
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(AppStrings.ltp, style: textTheme.labelSmall),
            const Spacer(),
            ExchangeToggle(
              selected: exchange,
              onChanged: ref
                  .read(orderDraftProvider(args).notifier)
                  .setExchange,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            FlashOnChange(
              value: quote.ltp,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
                child: Text(
                  Formatters.money(quote.ltp),
                  style: textTheme.headlineMedium!.tabular,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: PriceChangeText(
                change: quote.change,
                percent: quote.changePercent,
                style: textTheme.bodyMedium,
                textAlign: TextAlign.start,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Today's chart at the selected exchange's price level.
class _TicketChart extends ConsumerWidget {
  const _TicketChart({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exchange = ref.watch(
      orderDraftProvider(args).select((d) => d.exchange),
    );
    return PriceChart(symbol: args.symbol, exchange: exchange);
  }
}

class _SideSelector extends ConsumerWidget {
  const _SideSelector({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final side = ref.watch(orderDraftProvider(args).select((d) => d.side));
    final notifier = ref.read(orderDraftProvider(args).notifier);
    return Row(
      children: [
        for (final option in OrderSide.values) ...[
          if (option != OrderSide.values.first)
            const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _SideButton(
              side: option,
              selected: option == side,
              onTap: () => notifier.setSide(option),
            ),
          ),
        ],
      ],
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.side,
    required this.selected,
    required this.onTap,
  });

  final OrderSide side;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = side.color(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        // Unselected sides keep a tint of their colour (Buy green, Sell
        // red), so the two actions are never confused at a glance.
        color: selected ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                side.label,
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: selected ? AppColors.onAccent : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityField extends ConsumerWidget {
  const _QuantityField({
    required this.args,
    required this.controller,
    required this.onChanged,
    required this.onStep,
  });

  final TicketArgs args;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = ref.watch(
      orderPreviewProvider(args).select((p) => p.quantityError),
    );
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.quantity, style: textTheme.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          onChanged: onChanged,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium!.tabular,
          // Signed/decimal keys stay enabled on purpose: bad input is
          // explained inline rather than silently swallowed.
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          inputFormatters: [LengthLimitingTextInputFormatter(10)],
          decoration: InputDecoration(
            errorText: error == null
                ? null
                : OrderMessages.quantityError(error),
            prefixIcon: IconButton(
              tooltip: '-1',
              icon: const Icon(Icons.remove_rounded),
              onPressed: () => onStep(-1),
            ),
            suffixIcon: IconButton(
              tooltip: '+1',
              icon: const Icon(Icons.add_rounded),
              onPressed: () => onStep(1),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderSummary extends ConsumerWidget {
  const _OrderSummary({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(
      orderPreviewProvider(args).select(
        (p) => (
          ltp: p.quote.ltp,
          value: p.orderValue,
          cash: p.availableCash,
          held: p.heldQuantity,
        ),
      ),
    );
    final value = summary.value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          children: [
            InfoRow(
              label: AppStrings.marketPrice,
              value: Formatters.money(summary.ltp),
            ),
            InfoRow(
              label: AppStrings.orderValue,
              value: value == null ? '—' : Formatters.money(value),
              emphasize: true,
            ),
            const Divider(height: AppSpacing.lg),
            InfoRow(
              label: AppStrings.availableBalance,
              value: Formatters.money(summary.cash),
            ),
            InfoRow(
              label: AppStrings.sharesHeld,
              value: Formatters.quantity(summary.held),
            ),
          ],
        ),
      ),
    );
  }
}

class _RejectionBanner extends ConsumerWidget {
  const _RejectionBanner({required this.args});

  final TicketArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Selecting the message string (not the rejection object) means this only
    // rebuilds when the text changes, e.g. as the shortfall moves with LTP.
    final message = ref.watch(
      orderPreviewProvider(args).select(
        (p) =>
            p.rejection == null ? null : OrderMessages.rejection(p.rejection!),
      ),
    );
    final loss = context.palette.loss;
    return AnimatedSize(
      duration: AppDurations.medium,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: loss.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: loss,
                    size: AppSizes.iconMd,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.tabular.copyWith(color: loss),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SubmitBar extends ConsumerWidget {
  const _SubmitBar({required this.args, required this.onSubmit});

  final TicketArgs args;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      orderPreviewProvider(args).select(
        (p) => (side: p.side, canSubmit: p.canSubmit, busy: p.isSubmitting),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: PrimaryButton(
        label: AppStrings.submitOrder(state.side.label, args.symbol),
        color: state.side.color(context),
        isLoading: state.busy,
        onPressed: state.canSubmit ? onSubmit : null,
      ),
    );
  }
}
