import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/services/storage_service.dart';

// Favorite dogs (by name). Replaces the Set + callbacks that were passed
// through MainScreen -> HomeScreen -> FavoritesScreen.
// Saved to disk, so favorites survive an app restart.
class FavoritesCubit extends Cubit<Set<String>> {
  FavoritesCubit({StorageService? storage})
    : _storage = storage,
      super(_load(storage));

  final StorageService? _storage;

  static Set<String> _load(StorageService? storage) =>
      storage?.loadStrings(StorageService.favoritesKey).toSet() ??
      const <String>{};

  void toggle(String dogName) {
    // New Set every time: the old state is never mutated
    final next = {...state};
    if (!next.remove(dogName)) next.add(dogName);
    emit(next);
  }

  // Called after every emit -> the new state is written to disk.
  @override
  void onChange(Change<Set<String>> change) {
    super.onChange(change);
    _storage?.saveStrings(
      StorageService.favoritesKey,
      change.nextState.toList(),
    );
  }
}
