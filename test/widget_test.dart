import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pawtime/blocs/cart/cart_bloc.dart';
import 'package:pawtime/blocs/cart/cart_event.dart';
import 'package:pawtime/blocs/points/points_cubit.dart';
import 'package:pawtime/blocs/walks/walks_bloc.dart';
import 'package:pawtime/blocs/walks/walks_event.dart';
import 'package:pawtime/blocs/walks/walks_state.dart';
import 'package:pawtime/blocs/auth/auth_cubit.dart';
import 'package:pawtime/blocs/favorites/favorites_cubit.dart';
import 'package:pawtime/blocs/theme/theme_cubit.dart';
import 'package:pawtime/main.dart';
import 'package:pawtime/models/reward.dart';
import 'package:pawtime/screens/volunteer/home_screen.dart';
import 'package:pawtime/services/storage_service.dart';

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  testWidgets('App starts on the login screen', (tester) async {
    await tester.pumpWidget(const PawTimeApp());
    expect(find.text('Welcome to PawTime'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  group('WalksBloc rules', () {
    test('one dog per day', () async {
      final bloc = WalksBloc();
      bloc.add(const BookWalkEvent(dogName: 'Max', slot: '10:00'));
      bloc.add(const BookWalkEvent(dogName: 'Luna', slot: '13:30'));
      await _settle();
      expect(bloc.state.bookings.length, 1);
      expect(bloc.state.bookingFor('Luna'), isNull);
      await bloc.close();
    });

    test(
      'booked -> reported -> confirmed, reported walk cannot be cancelled',
      () async {
        final bloc = WalksBloc();
        bloc.add(const BookWalkEvent(dogName: 'Max', slot: '10:00'));
        bloc.add(const ReportWalkEvent('Max'));
        bloc.add(const CancelWalkEvent('Max'));
        await _settle();
        final walk = bloc.state.bookingFor('Max')!;
        expect(walk.status, WalkStatus.reported);

        bloc.add(ConfirmWalkEvent(walk.id));
        await _settle();
        expect(bloc.state.bookingFor('Max')!.status, WalkStatus.confirmed);
        await bloc.close();
      },
    );

    test('after staff confirms, the dog can be booked again', () async {
      final bloc = WalksBloc();
      bloc.add(const BookWalkEvent(dogName: 'Max', slot: '10:30'));
      bloc.add(const ReportWalkEvent('Max'));
      await _settle();
      bloc.add(ConfirmWalkEvent(bloc.state.bookingFor('Max')!.id));
      await _settle();

      final tomorrow = DateTime.now().add(const Duration(days: 1));
      bloc.add(BookWalkEvent(dogName: 'Max', slot: '12:00', date: tomorrow));
      await _settle();
      expect(bloc.state.bookings.length, 2);
      expect(bloc.state.activeFor('Max')!.slot, '12:00');
      await bloc.close();
    });

    test('staff cannot confirm a walk without a photo report', () async {
      final bloc = WalksBloc();
      bloc.add(const BookWalkEvent(dogName: 'Max', slot: '10:00'));
      await _settle();
      bloc.add(ConfirmWalkEvent(bloc.state.bookingFor('Max')!.id));
      await _settle();
      expect(bloc.state.bookingFor('Max')!.status, WalkStatus.booked);
      await bloc.close();
    });
  });

  group('Paw Points', () {
    test('confirmed walk is paid only once', () async {
      final points = PointsCubit();
      final start = points.state.balance;
      final walk = WalkBooking(
        id: 'w1',
        dogName: 'Max',
        slot: '10:00',
        date: DateTime.now(),
        status: WalkStatus.confirmed,
      );
      points.awardWalk(walk);
      points.awardWalk(walk);
      expect(points.state.balance, start + PointsCubit.pointsPerWalk);
      await points.close();
    });

    test('cannot spend more than the balance', () async {
      final points = PointsCubit();
      expect(points.spend(points.state.balance + 1, 'Too much'), isFalse);
      expect(points.spend(40, 'Volunteer pin'), isTrue);
      await points.close();
    });

    test('cart: add, no duplicates, remove', () async {
      final cart = CartBloc();
      cart.add(AddRewardEvent(shelterRewards.first));
      cart.add(AddRewardEvent(shelterRewards.first)); // no duplicates
      await _settle();
      expect(cart.state.count, 1);
      expect(cart.state.totalPrice, shelterRewards.first.cost);
      cart.add(RemoveRewardEvent(shelterRewards.first.id));
      await _settle();
      expect(cart.state.count, 0);
      await cart.close();
    });
  });

  // "Kill app & restart": a NEW bloc reads what the old one saved.
  group('Local storage', () {
    late StorageService storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await StorageService.init();
    });

    test('favorites survive a restart', () async {
      final before = FavoritesCubit(storage: storage)..toggle('Max');
      await before.close();

      final after = FavoritesCubit(storage: storage);
      expect(after.state, {'Max'});
      await after.close();
    });

    test('walk bookings survive a restart', () async {
      final before = WalksBloc(storage: storage)
        ..add(const BookWalkEvent(dogName: 'Luna', slot: '13:30'));
      await _settle();
      await before.close();

      final after = WalksBloc(storage: storage);
      expect(after.state.bookingFor('Luna')?.slot, '13:30');
      await after.close();
    });

    test('cart and Paw Points survive a restart', () async {
      final cart = CartBloc(storage: storage)
        ..add(AddRewardEvent(shelterRewards.first));
      final points = PointsCubit(storage: storage);
      final balance = points.spend(40, 'Volunteer pin')
          ? points.state.balance
          : -1;
      await _settle();
      await cart.close();
      await points.close();

      expect(CartBloc(storage: storage).state.count, 1);
      expect(PointsCubit(storage: storage).state.balance, balance);
    });

    test('theme mode is saved', () async {
      final theme = ThemeCubit(storage: storage)..toggle();
      await theme.close();
      expect(storage.loadThemeMode(), ThemeMode.dark);
    });
  });

  testWidgets('search waits 400 ms after typing (debounce)', (tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit()),
          BlocProvider(create: (_) => FavoritesCubit()),
          BlocProvider(create: (_) => WalksBloc()),
          BlocProvider(create: (_) => PointsCubit()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    expect(find.text('Max'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'luna');

    // 200 ms later: still typing time -> list not filtered yet
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Max'), findsOneWidget);

    // 400 ms after the last key press -> filtered
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Max'), findsNothing);
    expect(find.text('Luna'), findsOneWidget);
  });
}
