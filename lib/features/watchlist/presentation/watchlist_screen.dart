import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../market/presentation/widgets/quote_row.dart';
import '../application/watchlists_notifier.dart';
import '../domain/watchlist.dart';
import 'widgets/stock_picker_sheet.dart';
import 'widgets/watchlist_tabs.dart';

enum _ListAction { rename, delete }

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  static String? _nameError(WatchlistNameError? error) => switch (error) {
    null => null,
    WatchlistNameError.empty => AppStrings.errorNameEmpty,
    WatchlistNameError.tooLong => AppStrings.errorNameTooLong(
      AppConstants.maxWatchlistNameLength,
    ),
    WatchlistNameError.duplicate => AppStrings.errorNameTaken,
  };

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(watchlistsProvider.notifier);
    final name = await AppDialogs.textInput(
      context,
      title: AppStrings.newWatchlist,
      hint: AppStrings.watchlistName,
      confirmLabel: AppStrings.create,
      maxLength: AppConstants.maxWatchlistNameLength,
      validator: (value) => _nameError(notifier.validateName(value)),
    );
    if (name != null) notifier.create(name);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    Watchlist list,
  ) async {
    final notifier = ref.read(watchlistsProvider.notifier);
    final name = await AppDialogs.textInput(
      context,
      title: AppStrings.renameWatchlist,
      hint: AppStrings.watchlistName,
      confirmLabel: AppStrings.save,
      initialValue: list.name,
      maxLength: AppConstants.maxWatchlistNameLength,
      validator: (value) =>
          _nameError(notifier.validateName(value, excludingId: list.id)),
    );
    if (name != null) notifier.rename(list.id, name);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Watchlist list,
  ) async {
    final confirmed = await AppDialogs.confirm(
      context,
      title: AppStrings.deleteWatchlist,
      message: AppStrings.deleteWatchlistMessage(list.name),
      confirmLabel: AppStrings.delete,
      destructive: true,
    );
    if (confirmed ?? false) {
      ref.read(watchlistsProvider.notifier).delete(list.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(watchlistsProvider.select((s) => s.selected));

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navWatchlist),
        actions: [
          if (selected != null) ...[
            IconButton(
              tooltip: AppStrings.editStocks,
              icon: const Icon(Icons.playlist_add_rounded),
              onPressed: () => _editStocks(context, ref, selected),
            ),
            PopupMenuButton<_ListAction>(
              onSelected: (action) => switch (action) {
                _ListAction.rename => _rename(context, ref, selected),
                _ListAction.delete => _delete(context, ref, selected),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _ListAction.rename,
                  child: Text(AppStrings.renameWatchlist),
                ),
                PopupMenuItem(
                  value: _ListAction.delete,
                  child: Text(AppStrings.deleteWatchlist),
                ),
              ],
            ),
          ],
        ],
      ),
      body: selected == null
          ? EmptyState(
              icon: Icons.bookmarks_outlined,
              title: AppStrings.noWatchlistsTitle,
              message: AppStrings.noWatchlistsMessage,
              actionLabel: AppStrings.newWatchlist,
              onAction: () => _create(context, ref),
            )
          : Column(
              children: [
                WatchlistTabs(onCreate: () => _create(context, ref)),
                const Divider(),
                Expanded(
                  child: selected.symbols.isEmpty
                      ? EmptyState(
                          icon: Icons.playlist_add_rounded,
                          title: AppStrings.emptyWatchlistTitle,
                          message: AppStrings.emptyWatchlistMessage,
                          actionLabel: AppStrings.addStocks,
                          onAction: () => _editStocks(context, ref, selected),
                        )
                      : _WatchlistRows(watchlist: selected),
                ),
              ],
            ),
    );
  }

  Future<void> _editStocks(
    BuildContext context,
    WidgetRef ref,
    Watchlist list,
  ) async {
    final symbols = await StockPickerSheet.show(
      context,
      selected: list.symbols.toSet(),
    );
    if (symbols != null) {
      ref.read(watchlistsProvider.notifier).setSymbols(list.id, symbols);
    }
  }
}

/// Reorderable, swipe-to-remove rows. Rows are keyed by symbol, so after a
/// reorder each row keeps watching its own symbol's price stream.
class _WatchlistRows extends ConsumerWidget {
  const _WatchlistRows({required this.watchlist});

  final Watchlist watchlist;

  void _remove(BuildContext context, WidgetRef ref, String symbol) {
    final notifier = ref.read(watchlistsProvider.notifier);
    final index = notifier.removeSymbol(watchlist.id, symbol);
    if (index < 0) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: AppDurations.snackbar,
          content: Text(AppStrings.removedFromWatchlist(symbol)),
          action: SnackBarAction(
            label: AppStrings.undo,
            onPressed: () => notifier.insertSymbol(watchlist.id, symbol, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final symbols = watchlist.symbols;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: symbols.length,
      itemExtent: AppSizes.quoteRowExtent,
      onReorder: (from, to) =>
          ref.read(watchlistsProvider.notifier).reorder(watchlist.id, from, to),
      proxyDecorator: (child, _, __) =>
          Material(elevation: 6, color: palette.surfaceRaised, child: child),
      itemBuilder: (context, index) {
        final symbol = symbols[index];
        return Dismissible(
          key: ValueKey(symbol),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => _remove(context, ref, symbol),
          background: Container(
            color: palette.loss,
            alignment: Alignment.centerRight,
            padding: AppSpacing.screenH,
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.white,
            ),
          ),
          child: QuoteRow(
            symbol: symbol,
            onTap: () => context.push(AppRoutes.ticket(symbol)),
            trailing: ReorderableDragStartListener(
              index: index,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: palette.textTertiary,
                  size: AppSizes.iconMd,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
