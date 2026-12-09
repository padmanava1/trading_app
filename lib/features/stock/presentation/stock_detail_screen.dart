import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/flash_on_change.dart';
import '../../../core/widgets/info_row.dart';
import '../../../core/widgets/price_change_text.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/range_bar.dart';
import '../../../core/widgets/stat_grid.dart';
import '../../market/application/chart_providers.dart';
import '../../market/application/market_providers.dart';
import '../../market/data/stock_catalog.dart';
import '../../market/domain/chart_range.dart';
import '../../market/domain/exchange.dart';
import '../../market/domain/price_band.dart';
import '../../market/presentation/widgets/exchange_toggle.dart';
import '../../market/presentation/widgets/price_chart.dart';
import '../../portfolio/application/holdings_providers.dart';
import '../../trading/domain/order.dart';
import '../../trading/presentation/order_ui.dart';
import '../data/stock_profiles.dart';

/// Overview of one stock: live price on NSE or BSE, a chart over
/// 1D–5Y, the user's position, the day's and year's range, fundamentals
/// and a Buy / Sell bar.
///
/// Every section watches only the data it shows, so a tick updates the
/// price, chart tip and price-based figures, not the whole page.
class StockDetailScreen extends StatefulWidget {
  const StockDetailScreen({
    super.key,
    required this.symbol,
    this.initialExchange = Exchange.nse,
  });

  final String symbol;
  final Exchange initialExchange;

  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  ChartRange _range = ChartRange.day;
  late Exchange _exchange = widget.initialExchange;

  @override
  Widget build(BuildContext context) {
    final symbol = widget.symbol;
    final stock = StockCatalog.bySymbol(symbol)!;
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
                    children: [
                      _PriceHeader(
                        symbol: symbol,
                        exchange: _exchange,
                        range: _range,
                        onExchange: (e) => setState(() => _exchange = e),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PriceChart(
                        symbol: symbol,
                        range: _range,
                        exchange: _exchange,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ChartRangeTabs(
                        selected: _range,
                        onChanged: (r) => setState(() => _range = r),
                      ),
                      _PositionCard(symbol: symbol),
                      _Section(
                        title: AppStrings.performance,
                        child: _Performance(
                          symbol: symbol,
                          exchange: _exchange,
                        ),
                      ),
                      _Section(
                        title: AppStrings.fundamentals,
                        child: _Fundamentals(
                          symbol: symbol,
                          exchange: _exchange,
                        ),
                      ),
                      _Section(
                        title: AppStrings.about,
                        child: _About(symbol: symbol),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        AppStrings.simulatedData,
                        style: textTheme.bodySmall!.copyWith(
                          color: context.palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                _TradeBar(symbol: symbol, exchange: _exchange),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceHeader extends ConsumerWidget {
  const _PriceHeader({
    required this.symbol,
    required this.exchange,
    required this.range,
    required this.onExchange,
  });

  final String symbol;
  final Exchange exchange;
  final ChartRange range;
  final ValueChanged<Exchange> onExchange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(exchangeQuoteProvider((symbol, exchange)));
    final first = ref.watch(
      chartDataProvider((
        symbol,
        range,
      )).select((d) => d.samples.isEmpty ? null : d.samples.first),
    );
    final baseline = range.baseline(
      quote,
      first == null ? null : first + exchange.basisFor(symbol).paise,
    );
    final change = quote.ltp - baseline;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                // Shifted left by the flash padding so the digits align
                // with the page edge while the highlight bleeds outward.
                child: Transform.translate(
                  offset: const Offset(-AppSpacing.xs, 0),
                  child: FlashOnChange(
                    value: quote.ltp,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Text(
                        Formatters.money(quote.ltp),
                        style: textTheme.headlineMedium!.tabular,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            ExchangeToggle(selected: exchange, onChanged: onExchange),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            PriceChangeText(
              change: change,
              percent: change.percentOf(baseline),
              style: textTheme.bodyMedium,
              textAlign: TextAlign.start,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(range.caption, style: textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}

/// The user's live position in this stock; hidden when not held. Valued on
/// NSE, like the Holdings tab, so both always agree.
class _PositionCard extends ConsumerWidget {
  const _PositionCard({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(holdingValuationProvider(symbol));
    if (position == null) return const SizedBox.shrink();
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.yourInvestment,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              InfoRow(
                label: AppStrings.shares,
                value: Formatters.quantity(position.quantity),
              ),
              InfoRow(
                label: AppStrings.avgPrice,
                value: Formatters.money(position.averageCost),
              ),
              InfoRow(
                label: AppStrings.currentValue,
                value: Formatters.money(position.currentValue),
              ),
              InfoRow(
                label: AppStrings.returns,
                value:
                    '${Formatters.signedMoney(position.pnl)} '
                    '(${Formatters.signedPercent(position.pnlPercent)})',
                valueColor: palette.forSign(position.pnl.paise.sign),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Performance extends ConsumerWidget {
  const _Performance({required this.symbol, required this.exchange});

  final String symbol;
  final Exchange exchange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(exchangeQuoteProvider((symbol, exchange)));
    final year = ref.watch(yearRangeProvider(symbol));
    final basis = exchange.basisFor(symbol);
    // Past year's closes plus today's live range.
    final yearLow = year.low + basis < quote.low ? year.low + basis : quote.low;
    final yearHigh = year.high + basis > quote.high
        ? year.high + basis
        : quote.high;

    return Column(
      children: [
        RangeBar(
          lowLabel: AppStrings.todaysLow,
          highLabel: AppStrings.todaysHigh,
          low: quote.low,
          high: quote.high,
          value: quote.ltp,
        ),
        const SizedBox(height: AppSpacing.lg),
        RangeBar(
          lowLabel: AppStrings.week52Low,
          highLabel: AppStrings.week52High,
          low: yearLow,
          high: yearHigh,
          value: quote.ltp,
        ),
        const SizedBox(height: AppSpacing.md),
        StatGrid(
          stats: [
            (label: AppStrings.open, value: Formatters.price(quote.open)),
            (
              label: AppStrings.prevClose,
              value: Formatters.price(quote.previousClose),
            ),
            (
              label: AppStrings.lowerCircuit,
              value: Formatters.price(
                PriceBand.lowerCircuit(quote.previousClose),
              ),
            ),
            (
              label: AppStrings.upperCircuit,
              value: Formatters.price(
                PriceBand.upperCircuit(quote.previousClose),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Fundamentals extends ConsumerWidget {
  const _Fundamentals({required this.symbol, required this.exchange});

  final String symbol;
  final Exchange exchange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = StockProfiles.of(symbol);
    if (profile == null) return const SizedBox.shrink();
    final ltp = ref.watch(
      exchangeQuoteProvider((symbol, exchange)).select((q) => q.ltp),
    );
    return StatGrid(
      stats: [
        (
          label: AppStrings.marketCap,
          value: Formatters.crore(profile.marketCapCrore(ltp)),
        ),
        (
          label: AppStrings.peRatio,
          value: Formatters.ratio(profile.priceToEarnings(ltp)),
        ),
        (
          label: AppStrings.pbRatio,
          value: Formatters.ratio(profile.priceToBook(ltp)),
        ),
        (
          label: AppStrings.dividendYield,
          value: Formatters.percent(profile.dividendYield(ltp)),
        ),
        (label: AppStrings.epsTtm, value: Formatters.price(profile.eps)),
        (
          label: AppStrings.bookValue,
          value: Formatters.price(profile.bookValue),
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final profile = StockProfiles.of(symbol);
    if (profile == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(profile.about, style: textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        InfoRow(label: AppStrings.sector, value: profile.sector),
        Container(height: 1, color: palette.divider),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Sell (red) and Buy (green) actions; opens the ticket on the selected
/// exchange.
class _TradeBar extends StatelessWidget {
  const _TradeBar({required this.symbol, required this.exchange});

  final String symbol;
  final Exchange exchange;

  @override
  Widget build(BuildContext context) {
    Widget action(OrderSide side) => Expanded(
      child: PrimaryButton(
        label: side.label,
        color: side.color(context),
        onPressed: () => context.push(
          AppRoutes.ticket(
            symbol,
            side: side,
            exchange: exchange,
            fromStockPage: true,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          action(OrderSide.sell),
          const SizedBox(width: AppSpacing.md),
          action(OrderSide.buy),
        ],
      ),
    );
  }
}
