import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/charts/donut_painter.dart';
import '../../application/holdings_providers.dart';
import '../../domain/allocation.dart';

/// Donut of how current value splits across holdings, with a labelled
/// legend (so identity never relies on colour alone).
///
/// Slices keep their order and colour while prices tick (ranked by amount
/// invested); only their sizes move. Hidden for a single holding, where a
/// full ring would say nothing.
class AllocationCard extends ConsumerWidget {
  const AllocationCard({super.key});

  static String _percent(int permille) => '${permille ~/ 10}.${permille % 10}%';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allocation = ref.watch(allocationProvider);
    if (allocation.slices.length < 2) return const SizedBox.shrink();

    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final heldCount = ref.watch(heldSymbolsProvider.select((s) => s.length));

    Color colorOf(int index, AllocationSlice slice) =>
        slice.isOther ? palette.chartOther : palette.chartSeries[index];

    final slices = allocation.slices;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            SizedBox.square(
              dimension: AppSizes.donutSize,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: DonutPainter(
                    thickness: AppSizes.donutThickness,
                    segments: [
                      for (var i = 0; i < slices.length; i++)
                        (
                          fraction: slices[i].permille / 1000,
                          color: colorOf(i, slices[i]),
                        ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.allocation,
                          style: textTheme.labelSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          AppStrings.holdingsCount(heldCount),
                          style: textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xl),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < slices.length; i++)
                    _LegendRow(
                      color: colorOf(i, slices[i]),
                      label: slices[i].symbol ?? AppStrings.allocationOther,
                      value: _percent(slices[i].permille),
                      textStyle: textTheme.bodySmall!.tabular,
                      labelColor: palette.textPrimary,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
    required this.textStyle,
    required this.labelColor,
  });

  final Color color;
  final String label;
  final String value;
  final TextStyle textStyle;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Container(
            width: AppSizes.legendSwatch,
            height: AppSizes.legendSwatch,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppSizes.legendSwatch / 4),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle.copyWith(color: labelColor),
            ),
          ),
          Text(value, style: textStyle),
        ],
      ),
    );
  }
}
