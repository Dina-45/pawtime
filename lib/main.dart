import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/auth/auth_cubit.dart';
import 'package:pawtime/blocs/cart/cart_bloc.dart';
import 'package:pawtime/blocs/diary/diary_cubit.dart';
import 'package:pawtime/blocs/favorites/favorites_cubit.dart';
import 'package:pawtime/blocs/points/points_cubit.dart';
import 'package:pawtime/blocs/theme/theme_cubit.dart';
import 'package:pawtime/blocs/walks/walks_bloc.dart';
import 'package:pawtime/blocs/walks/walks_state.dart';
import 'package:pawtime/screens/auth/login_screen.dart';
import 'package:pawtime/services/storage_service.dart';
import 'package:pawtime/theme/app_theme.dart';

Future<void> main() async {
  // Needed before using plugins (SharedPreferences) ahead of runApp()
  WidgetsFlutterBinding.ensureInitialized();

  // 1) Open local storage and read the saved theme BEFORE the first frame
  final storage = await StorageService.init();
  final themeMode = storage.loadThemeMode();

  // 2) Start the app with the data that was saved on disk
  runApp(PawTimeApp(storage: storage, initialThemeMode: themeMode));
}

class PawTimeApp extends StatelessWidget {
  const PawTimeApp({
    super.key,
    this.storage,
    this.initialThemeMode = ThemeMode.light,
  });

  // null in tests -> blocs work only in memory
  final StorageService? storage;
  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    // Providers are ABOVE MaterialApp, so every screen (volunteer AND staff)
    // works with the same data.
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit()),
        BlocProvider(
          create: (_) =>
              ThemeCubit(initial: initialThemeMode, storage: storage),
        ),
        BlocProvider(create: (_) => FavoritesCubit(storage: storage)),
        BlocProvider(create: (_) => WalksBloc(storage: storage)),
        BlocProvider(create: (_) => PointsCubit(storage: storage)),
        BlocProvider(create: (_) => CartBloc(storage: storage)),
        BlocProvider(create: (_) => DiaryCubit()),
      ],
      // BLoC-to-BLoC connection: staff confirms a walk in WalksBloc ->
      // PointsCubit pays Paw Points for it.
      child: BlocListener<WalksBloc, WalksState>(
        listenWhen: (prev, curr) =>
            curr.withStatus(WalkStatus.confirmed).length !=
            prev.withStatus(WalkStatus.confirmed).length,
        listener: (context, state) {
          final points = context.read<PointsCubit>();
          for (final walk in state.withStatus(WalkStatus.confirmed)) {
            points.awardWalk(walk);
          }
        },
        // Rebuilds MaterialApp when the theme is switched in Profile
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) => MaterialApp(
            title: 'PawTime',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: const LoginScreen(),
          ),
        ),
      ),
    );
  }
}
