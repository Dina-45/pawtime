import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/cart/cart_event.dart';
import 'package:pawtime/blocs/cart/cart_state.dart';
import 'package:pawtime/models/reward.dart';
import 'package:pawtime/services/storage_service.dart';

// The cart is saved to disk, so it survives an app restart.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({StorageService? storage})
    : _storage = storage,
      super(
        CartState(
          items:
              storage?.loadList(StorageService.cartKey, Reward.fromJson) ??
              const [],
        ),
      ) {
    // Add: NEW list, the old one is never changed.
    // A reward is a single item (one pin, one T-shirt), so no duplicates.
    on<AddRewardEvent>((event, emit) {
      if (state.contains(event.reward)) return;
      emit(CartState(items: [...state.items, event.reward]));
    });

    // Remove one reward by id
    on<RemoveRewardEvent>((event, emit) {
      emit(
        CartState(
          items: state.items.where((r) => r.id != event.rewardId).toList(),
        ),
      );
    });

    // Empty the cart
    on<ClearCartEvent>((event, emit) => emit(const CartState()));
  }

  final StorageService? _storage;

  // Called after every emit -> the cart is written to disk.
  @override
  void onChange(Change<CartState> change) {
    super.onChange(change);
    _storage?.saveList(
      StorageService.cartKey,
      change.nextState.items.map((r) => r.toJson()).toList(),
    );
  }
}
