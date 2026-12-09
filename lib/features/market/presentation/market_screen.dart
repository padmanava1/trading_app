import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/widgets/live_indicator.dart';
import '../application/market_providers.dart';
import '../data/stock_catalog.dart';
import 'widgets/feed_settings_sheet.dart';
import 'widgets/quote_row.dart';

/// Live overview of all stocks in the catalog.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const stocks = StockCatalog.stocks;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text(AppStrings.marketTitle),
            SizedBox(width: AppSpacing.md),
            _FeedStatus(),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.feedSettings,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => FeedSettingsSheet.show(context),
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: stocks.length,
        itemExtent: AppSizes.quoteRowExtent,
        itemBuilder: (context, index) {
          final symbol = stocks[index].symbol;
          return QuoteRow(
            key: ValueKey(symbol),
            symbol: symbol,
            showSparkline: true,
            onTap: () => context.push(AppRoutes.ticket(symbol)),
          );
        },
      ),
    );
  }
}

class _FeedStatus extends ConsumerWidget {
  const _FeedStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPaused = ref.watch(feedConfigProvider.select((c) => c.isPaused));
    return LiveIndicator(
      isLive: !isPaused,
      label: isPaused ? AppStrings.paused : AppStrings.live,
    );
  }
}
