import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/exchange.dart';

/// Compact `NSE | BSE` segmented switch.
class ExchangeToggle extends StatelessWidget {
  const ExchangeToggle({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Exchange selected;
  final ValueChanged<Exchange> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = Theme.of(context).textTheme.labelSmall!;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final exchange in Exchange.values)
            Semantics(
              button: true,
              selected: exchange == selected,
              child: GestureDetector(
                onTap: () => onChanged(exchange),
                child: AnimatedContainer(
                  duration: AppDurations.short,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: exchange == selected ? palette.surface : null,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: exchange == selected
                        ? const [
                            BoxShadow(
                              color: Color(0x1A000000),
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    exchange.label,
                    style: style.copyWith(
                      color: exchange == selected
                          ? palette.textPrimary
                          : palette.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
