import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Minimal persistence contract used by every repository.
///
/// Values are JSON strings, so the storage engine stays swappable and no
/// type adapters / code generation are needed. Reads are synchronous because
/// the store is fully loaded into memory at startup.
abstract interface class KeyValueStore {
  String? read(String key);

  Future<void> write(String key, String value);

  /// Writes several keys in one operation, so related state (wallet,
  /// holdings, orders) is never persisted half-updated.
  Future<void> writeAll(Map<String, String> entries);

  Future<void> delete(String key);
}

/// Overridden in `main` with the opened store.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw UnimplementedError('keyValueStoreProvider not overridden'),
);

final class HiveKeyValueStore implements KeyValueStore {
  HiveKeyValueStore._(this._box);

  final Box<String> _box;

  /// Opens (or recovers) the app box. If the box file is corrupted it is
  /// deleted and recreated so the app can still start with defaults.
  static Future<HiveKeyValueStore> open(String boxName) async {
    await Hive.initFlutter();
    try {
      return HiveKeyValueStore._(await Hive.openBox<String>(boxName));
    } on Object catch (error, stack) {
      debugPrint('Storage corrupted, resetting "$boxName": $error\n$stack');
      await Hive.deleteBoxFromDisk(boxName);
      return HiveKeyValueStore._(await Hive.openBox<String>(boxName));
    }
  }

  @override
  String? read(String key) => _box.get(key);

  @override
  Future<void> write(String key, String value) => _box.put(key, value);

  @override
  Future<void> writeAll(Map<String, String> entries) => _box.putAll(entries);

  @override
  Future<void> delete(String key) => _box.delete(key);
}

/// Volatile store for tests and previews.
final class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? seed]) : _data = {...?seed};

  final Map<String, String> _data;

  Map<String, String> get snapshot => Map.unmodifiable(_data);

  @override
  String? read(String key) => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> writeAll(Map<String, String> entries) async =>
      _data.addAll(entries);

  @override
  Future<void> delete(String key) async => _data.remove(key);
}
