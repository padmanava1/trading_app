import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../market/data/stock_catalog.dart';

/// Multi-select picker over the stock catalog. Resolves to the new selection,
/// or `null` if dismissed.
class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({super.key, required this.initialSelection});

  final Set<String> initialSelection;

  static Future<Set<String>?> show(
    BuildContext context, {
    required Set<String> selected,
  }) {
    return showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => StockPickerSheet(initialSelection: selected),
    );
  }

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  late final Set<String> _selected = {...widget.initialSelection};

  void _toggle(String symbol) => setState(() {
    if (!_selected.remove(symbol)) _selected.add(symbol);
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: AppSpacing.screenH,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.selectStocks,
                      style: textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    AppStrings.selectedCount(_selected.length),
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: StockCatalog.stocks.length,
                itemBuilder: (context, index) {
                  final stock = StockCatalog.stocks[index];
                  final checked = _selected.contains(stock.symbol);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: (_) => _toggle(stock.symbol),
                    activeColor: palette.brand,
                    controlAffinity: ListTileControlAffinity.trailing,
                    title: Text(stock.symbol, style: textTheme.titleSmall),
                    subtitle: Text(stock.name, style: textTheme.bodySmall),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_selected),
                child: const Text(AppStrings.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
