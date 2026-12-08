import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/market_providers.dart';
import '../../data/stock_catalog.dart';

/// Debug sheet for tuning the mock feed's tick rate and pausing it.
class FeedSettingsSheet extends ConsumerWidget {
  const FeedSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => const FeedSettingsSheet(),
    );
  }

  static String _formatRate(double rate) =>
      rate == rate.roundToDouble() ? rate.toStringAsFixed(0) : '$rate';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(feedConfigProvider);
    final notifier = ref.read(feedConfigProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final rate = config.ticksPerSecondPerStock;
    final overall = rate * StockCatalog.stocks.length;
    const steps =
        (FeedConstants.maxTicksPerSecondPerStock -
            FeedConstants.minTicksPerSecondPerStock) /
        FeedConstants.minTicksPerSecondPerStock;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.feedSettings, style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(AppStrings.tickRate, style: textTheme.bodyMedium),
                ),
                Text(
                  AppStrings.ticksPerSecond(_formatRate(rate)),
                  style: textTheme.titleMedium!.tabular,
                ),
              ],
            ),
            Slider(
              value: rate,
              min: FeedConstants.minTicksPerSecondPerStock,
              max: FeedConstants.maxTicksPerSecondPerStock,
              divisions: steps.round(),
              label: _formatRate(rate),
              onChanged: notifier.setTickRate,
            ),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final preset in FeedConstants.presets)
                  ChoiceChip(
                    label: Text(AppStrings.ticksPerSecond(_formatRate(preset))),
                    selected: rate == preset,
                    onSelected: (_) => notifier.setTickRate(preset),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.overallTickRate(_formatRate(overall)),
              style: textTheme.bodyMedium!.tabular,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.stressHint,
              style: textTheme.bodySmall!.copyWith(color: palette.textTertiary),
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: notifier.togglePaused,
              icon: Icon(
                config.isPaused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
              ),
              label: Text(
                config.isPaused ? AppStrings.resumeFeed : AppStrings.pauseFeed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
