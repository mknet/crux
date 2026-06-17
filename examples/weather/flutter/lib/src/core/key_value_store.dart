import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'types.dart';

/// Handles [EffectKeyValue] using `shared_preferences`.
class CruxKeyValueStore {
  Future<KeyValueResult> handle(KeyValueOperation op) async {
    final prefs = await SharedPreferences.getInstance();

    return switch (op) {
      KvGet(key: final key) => _get(prefs, key),
      KvSet(key: final key, value: final value) => _set(prefs, key, value),
      KvDelete(key: final key) => _delete(prefs, key),
      KvExists(key: final key) => _exists(prefs, key),
      KvListKeys(prefix: final prefix) => _listKeys(prefs, prefix),
    };
  }

  KeyValueResult _get(SharedPreferences prefs, String key) {
    final stored = prefs.getString(key);
    return KeyValueResultOk(KvResponseGet(_toValue(stored)));
  }

  Future<KeyValueResult> _set(
      SharedPreferences prefs, String key, List<int> value) async {
    final previous = prefs.getString(key);
    final newValue = utf8.decode(value);
    await prefs.setString(key, newValue);
    return KeyValueResultOk(KvResponseSet(_toValue(previous)));
  }

  Future<KeyValueResult> _delete(SharedPreferences prefs, String key) async {
    final previous = prefs.getString(key);
    await prefs.remove(key);
    return KeyValueResultOk(KvResponseDelete(_toValue(previous)));
  }

  KeyValueResult _exists(SharedPreferences prefs, String key) {
    return KeyValueResultOk(KvResponseExists(prefs.containsKey(key)));
  }

  KeyValueResult _listKeys(SharedPreferences prefs, String prefix) {
    final keys =
        prefs.getKeys().where((k) => k.startsWith(prefix)).toList()..sort();
    return KeyValueResultOk(KvResponseListKeys(keys, 0));
  }

  KvValue _toValue(String? stored) {
    if (stored == null) return KvValueNone();
    return KvValueBytes(utf8.encode(stored));
  }
}
