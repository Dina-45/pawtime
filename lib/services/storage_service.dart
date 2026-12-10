import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The only place that reads and writes app data on the device disk.
///
/// SharedPreferences keeps simple key-value pairs in a file on the phone
/// (NSUserDefaults on iOS, an XML file on Android, localStorage on the web).
/// Lists of objects are saved as one JSON string: jsonEncode -> setString,
/// and read back with getString -> jsonDecode -> Model.fromJson.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  // Keys of the saved values
  static const themeKey = 'theme_mode';
  static const favoritesKey = 'favorites';
  static const walksKey = 'walks';
  static const pointsKey = 'points_history';
  static const cartKey = 'cart';

  /// Opens the storage. Called once in main() BEFORE runApp().
  static Future<StorageService> init() async =>
      StorageService(await SharedPreferences.getInstance());

  bool has(String key) => _prefs.containsKey(key);

  // ---- Theme ----

  ThemeMode loadThemeMode() {
    final saved = _prefs.getString(themeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.light,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setString(themeKey, mode.name);

  // ---- Simple list of strings (favorite dog names) ----

  List<String> loadStrings(String key) => _prefs.getStringList(key) ?? [];

  Future<void> saveStrings(String key, List<String> values) =>
      _prefs.setStringList(key, values);

  // ---- List of objects as JSON ----

  /// Returns an empty list if nothing is saved or the data is broken,
  /// so a bad file on disk can never crash the app on start.
  List<T> loadList<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map((item) => fromJson(item as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveList(String key, List<Map<String, dynamic>> items) =>
      _prefs.setString(key, jsonEncode(items));
}
