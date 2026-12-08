import 'package:flutter/material.dart';

import '../money/money.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';

/// `+12.35 (+0.52%)` coloured green / red / neutral by sign.
class PriceChangeText extends StatelessWidget {
  const PriceChangeText({
    super.key,
    required this.change,
    required this.percent,
    this.style,
    this.showCurrency = false,
    this.textAlign = TextAlign.end,
  });

  final Money change;
  final double percent;
  final TextStyle? style;
  final bool showCurrency;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodySmall!;
    final color = context.palette.forSign(change.paise.sign);
    return Text(
      '${Formatters.signedMoney(change, symbol: showCurrency)} '
      '(${Formatters.signedPercent(percent)})',
      style: base.tabular.copyWith(color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
    );
  }
}
