import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/services/storage_service.dart';

// Light / dark theme.
// The saved mode is read in main() BEFORE runApp() and passed in here,
// so the first frame is already drawn in the right theme (no flash).
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({ThemeMode initial = ThemeMode.light, StorageService? storage})
    : _storage = storage,
      super(initial);

  final StorageService? _storage;

  bool get isDark => state == ThemeMode.dark;

  void toggle() => emit(isDark ? ThemeMode.light : ThemeMode.dark);

  // Called after every emit -> the choice is written to disk.
  @override
  void onChange(Change<ThemeMode> change) {
    super.onChange(change);
    _storage?.saveThemeMode(change.nextState);
  }
}
