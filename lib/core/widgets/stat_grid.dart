import 'package:flutter/material.dart';

import '../theme/app_dimens.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';

typedef Stat = ({String label, String value});

/// Two-column grid of `label / value` pairs for dense reference data.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.stats});

  final List<Stat> stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    Widget cell(Stat stat) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stat.label, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            stat.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium!.tabular.copyWith(
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        for (var i = 0; i < stats.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cell(stats[i])),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: i + 1 < stats.length
                    ? cell(stats[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
      ],
    );
  }
}
