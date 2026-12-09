import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/constants/app_constants.dart';
import 'core/storage/key_value_store.dart';
import 'features/market/application/market_providers.dart';
import 'features/market/application/price_history_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true;
  };

  final store = await HiveKeyValueStore.open(StorageKeys.boxName);
  final container = ProviderContainer(
    overrides: [keyValueStoreProvider.overrideWithValue(store)],
  );

  // Start the market feed immediately and keep it subscribed for the app's
  // lifetime, so every screen — whenever it opens — shows current prices.
  container.listen(quoteBookProvider, (_, _) {});
  // Charts need an unbroken history, so sampling runs even when none is shown.
  container.listen(sessionHistoryProvider, (_, _) {});

  runApp(
    UncontrolledProviderScope(container: container, child: const TradingApp()),
  );
}
