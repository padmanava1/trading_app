import 'package:flutter/material.dart';

import '../theme/app_dimens.dart';
import '../theme/app_palette.dart';

/// Small pill showing whether the market feed is streaming.
class LiveIndicator extends StatelessWidget {
  const LiveIndicator({super.key, required this.isLive, required this.label});

  final bool isLive;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = isLive ? palette.profit : palette.textTertiary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.liveDot,
            height: AppSizes.liveDot,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs + 1),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall!.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
