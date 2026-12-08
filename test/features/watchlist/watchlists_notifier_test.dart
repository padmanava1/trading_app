import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/watchlist/application/watchlists_notifier.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

import '../../helpers/test_harness.dart';

void main() {
  late InMemoryKeyValueStore store;

  setUp(() => store = InMemoryKeyValueStore());

  /// Builds a fresh container over [store], i.e. simulates an app restart.
  ({
    WatchlistsNotifier notifier,
    WatchlistsState Function() state,
    void Function() dispose,
  })
  boot() {
    final h = createHarness(store: store);
    return (
      notifier: h.container.read(watchlistsProvider.notifier),
      state: () => h.container.read(watchlistsProvider),
      dispose: h.container.dispose,
    );
  }

  test('seeds a default list on first launch', () {
    final app = boot();
    final list = app.state().selected!;
    expect(list.name, AppConstants.defaultWatchlistName);
    expect(list.symbols, AppConstants.defaultWatchlistSymbols);
    app.dispose();
  });

  test('create, rename, edit and reorder persist across restart', () async {
    final app = boot();
    expect(app.notifier.create('Banks'), isTrue);
    final id = app.state().selected!.id;
    app.notifier.setSymbols(id, {'HDFCBANK', 'SBIN', 'AXISBANK'});
    // Catalog order on add: HDFCBANK, SBIN, AXISBANK. Drag AXISBANK to top.
    app.notifier.reorder(id, 2, 0);
    expect(app.notifier.rename(id, 'PSU & Pvt Banks'), isTrue);
    app.dispose();
    await Future<void>.delayed(Duration.zero);

    final restarted = boot();
    final restored = restarted.state().watchlists.firstWhere((w) => w.id == id);
    expect(restored.name, 'PSU & Pvt Banks');
    expect(restored.symbols, ['AXISBANK', 'HDFCBANK', 'SBIN']);
    restarted.dispose();
  });

  test('reorder follows ReorderableListView index semantics', () {
    final app = boot();
    final id = app.state().selected!.id;
    // [RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK]: move RELIANCE below INFY.
    app.notifier.reorder(id, 0, 3);
    expect(app.state().selected!.symbols, [
      'TCS',
      'INFY',
      'RELIANCE',
      'HDFCBANK',
      'ICICIBANK',
    ]);
    app.dispose();
  });

  test('removed symbol is gone after restart; undo restores position', () {
    final app = boot();
    final id = app.state().selected!.id;
    final index = app.notifier.removeSymbol(id, 'INFY');
    expect(index, 2);
    expect(app.state().selected!.symbols, isNot(contains('INFY')));
    app.notifier.insertSymbol(id, 'INFY', index);
    expect(app.state().selected!.symbols[2], 'INFY');
    app.notifier.removeSymbol(id, 'TCS');
    app.dispose();

    final restarted = boot();
    expect(restarted.state().selected!.symbols, isNot(contains('TCS')));
    restarted.dispose();
  });

  test('validates names and allows deleting every list', () {
    final app = boot();
    expect(app.notifier.validateName('  '), WatchlistNameError.empty);
    expect(
      app.notifier.validateName('my watchlist'),
      WatchlistNameError.duplicate,
    );
    expect(app.notifier.validateName('x' * 30), WatchlistNameError.tooLong);
    expect(app.notifier.create(''), isFalse);

    app.notifier.delete(app.state().selected!.id);
    expect(app.state().selected, isNull);
    app.dispose();

    // Deleting everything persists as an empty list, not a re-seed.
    final restarted = boot();
    expect(restarted.state().watchlists, isEmpty);
    restarted.dispose();
  });

  test('ignores unknown or duplicate symbols in stored data', () {
    store = InMemoryKeyValueStore({
      'watchlists':
          '[{"id":"a","name":"Old","symbols":["TCS","DELISTED","TCS","ITC"]}]',
    });
    final app = boot();
    expect(app.state().selected!.symbols, ['TCS', 'ITC']);
    app.dispose();
  });
}
