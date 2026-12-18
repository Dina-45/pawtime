# 🐾 PawTime

A mobile app (Flutter) that connects an animal shelter with people who want to
spend time with shelter dogs by taking them on walks, without adopting.

## Problem
Shelter dogs need regular exercise, attention and social contact. Many people
want to help animals but cannot adopt a pet permanently. PawTime connects them:
users browse dogs, choose a time slot and book a walk. At the start the app
works with one shelter, without delivery: the dog is picked up and returned
at the shelter.

## Target user
People who love dogs but cannot adopt (students, people in rented flats,
volunteers) and want a safe, organised way to walk shelter dogs.

## Features (Milestone 1)
- Home screen with greeting, "Next walk" card and dog cards (photo, name, breed, age, tags)
- Favorite button ❤️ with live counter
- Dog details screen: photo with `Stack` overlay (age badge), tags, walk rules
- Time slot selection and "Book a Walk" button with booked state
- Profile screen: Paw Points, level, stats and walk history (demo data)
- Custom bottom navigation

## Milestone 2 — BLoC architecture (LW12)
All shared state moved from `setState` / `Provider` to `flutter_bloc`.
`MultiBlocProvider` sits above `MaterialApp`, so the volunteer part and the
staff part of the app work with the same data.

### Full walk flow
```
Volunteer books a dog ─► walks ─► sends geotagged photo (LW13)
        │                                   │
   WalksBloc: booked                  WalksBloc: reported
                                            │
              Shelter staff reviews photo + distance to shelter
                     │                                │
           WalksBloc: confirmed                WalksBloc: rejected
                     │                         (volunteer sends a new photo)
       PointsCubit: +30 Paw Points
                     │
   Rewards shop ─► CartBloc ─► Redeem ─► PointsCubit spends points
```

| BLoC / Cubit | What it holds | Used in |
|---|---|---|
| `AuthCubit` | `Initial → Loading → Success(role) / Error`; roles **volunteer** and **staff** | Login (`BlocConsumer`: listener = SnackBar + navigation by role) |
| `WalksBloc` | bookings with status; events `BookWalk`, `CancelWalk`, `ReportWalk`, `ConfirmWalk`, `RejectWalk` | Feed, Dog details, My Walks, Staff screen |
| `PointsCubit` | Paw Points history, balance, level | Profile, Feed, Rewards, Cart |
| `CartBloc` | rewards cart; events `ToggleReward`, `RemoveReward`, `ClearCart` | Rewards shop, Product detail, Cart |
| `FavoritesCubit` | `Set<String>` of favorite dogs | Feed, Favorites |
| `DiaryCubit` | geotagged walk photos | My Walks, Staff screen, Profile |

**Business rules live in the BLoCs, not in widgets:**
- One dog per day; one active booking per dog (a confirmed walk does not block a new one)
- A walk that already has a photo report cannot be cancelled
- Staff can confirm or reject **only** a reported walk
- Paw Points are given **only** for a walk confirmed by staff, and only once
  (`BlocListener<WalksBloc>` in `main.dart` → `PointsCubit.awardWalk`)
- You cannot redeem rewards for more points than you have

**Rewards shop:** shelter rewards (pin, bandana, treats, coffee voucher…) plus
the partner store loaded from the REST API (fakestoreapi.com, with loading,
error and retry states).

**Test accounts** (password `123456`):
- Volunteer: `aliya@narxoz.kz`
- Shelter staff: `staff@pawtime.kz`

How to demo: log in as the volunteer → book a dog → My Walks → take a photo →
save → log out → log in as staff → Confirm → log in as the volunteer again →
+30 Paw Points in Profile → spend them in the Rewards shop.

## Milestone 3 — Camera & GPS (LW13): "My Walks" photo journal
After a walk the volunteer takes a photo with the dog. The photo is geotagged,
so shelter staff can see the walk happened near the shelter.

- **Permissions:** `AndroidManifest.xml` (CAMERA, ACCESS_FINE/COARSE_LOCATION,
  READ_MEDIA_IMAGES) and `Info.plist` (NSCameraUsageDescription,
  NSPhotoLibraryUsageDescription, NSLocationWhenInUseUsageDescription)
- **Camera + Gallery** with `image_picker` (`imageQuality: 80`, `maxWidth: 1080`),
  preview with `Image.file()` inside `ClipRRect`, placeholder icon when empty
- **GPS** with `geolocator`: `checkPermission` / `requestPermission`, spinner while
  locating, latitude, longitude, altitude, accuracy (± m), timestamp.
  Location is fetched automatically after a photo is taken
- **GPS off →** dialog with `Geolocator.openLocationSettings()`
- **Denied / "Don't ask again" →** no crash: SnackBar or dialog with "Open settings"
- **Walk zone check:** distance to the shelter (`Geolocator.distanceBetween`),
  green if within 1 km (rule "new walkers walk only near the shelter")
- **Diary feed:** caption + Save → list with thumbnail, caption, coordinates,
  time, distance. Saving a photo marks today's walk as *reported*
  (staff confirms it on the Staff screen → Paw Points)

### Defense answers
**Why is `NSCameraUsageDescription` mandatory on iOS?**
iOS shows this text in the system permission dialog, so the user knows why the
app wants the camera. If the key is missing, iOS terminates the app the moment
it tries to access the camera, and App Store review rejects the build.

**What happens when the user chooses "Don't ask again" on Android?**
The permission becomes *permanently denied*: `request()` returns at once
without showing a dialog (`PermissionStatus.permanentlyDenied` /
`LocationPermission.deniedForever`). The app cannot ask again. It must explain
why the permission is needed and send the user to the app settings
(`openAppSettings()`), where only the user can turn it back on.

## Milestone 4 — Local storage & offline (LW14)
All important data is saved on the device with `shared_preferences`, so it
survives a **force-quit and restart** of the app.

| What | Where it is saved | How |
|---|---|---|
| Light / dark theme | `ThemeCubit` | `ThemeMode.name` string, read in `main()` **before `runApp()`** |
| Favorite dogs | `FavoritesCubit` | list of strings |
| Walk bookings + status | `WalksBloc` | `jsonEncode(WalkBooking.toJson())` |
| Paw Points history | `PointsCubit` | `jsonEncode(PointsTransaction.toJson())` |
| Rewards cart | `CartBloc` | `jsonEncode(Reward.toJson())` |

- `StorageService` (`lib/services/storage_service.dart`) is the only class that
  talks to the disk. Broken data never crashes the app: `loadList` returns an
  empty list on `FormatException` / `TypeError`.
- Every BLoC saves itself in `onChange()`, which runs after each `emit`, so
  the UI code does not need to remember to save.
- `main()` is `async`: `WidgetsFlutterBinding.ensureInitialized()` →
  `StorageService.init()` → `loadThemeMode()` → `runApp()`. The first frame is
  already in the right theme, without a light "flash".
- Theme switch: **Profile → Dark theme**.
- Tests in `test/widget_test.dart` ("Local storage" group) create a bloc,
  change it, close it, then create a **new** bloc and check the data is back.

**Kill & restart demo:** add a dog to favorites, book a walk, put a reward in
the cart, switch to dark theme → force-quit the app → open it again and log
in → everything is still there.

## Milestone 5 — Booking, staff screen & search (final)
- **Book up to 7 days ahead:** "Pick a day" row + 7 time slots; past slots
  today are crossed out. Rules live in `WalksBloc._onBook`, not in the UI:
  - one dog per day (`WalksState.walkOn(day)`),
  - one **active** booking per dog — a walk confirmed by staff is history and
    does not block a new booking (`WalksState.activeFor(dogName)`).
- **Staff screen redesign:** summary card (to review / booked / confirmed),
  "How it works" in 4 steps, sections with counters, clear empty states.
- **Real dark mode:** cards, inputs and buttons take their colors from the
  theme via `AppColors.card(context)`, `AppColors.text(context)`,
  `AppColors.accent(context)`.
- ⭐ **Bonus — search with debounce:** search field on the Feed filters dogs by
  name, breed or trait (start of words). A `Timer` of 400 ms restarts on every
  key press, so the list is filtered only when the user stops typing; the timer
  is cancelled in `dispose()`. Covered by the widget test
  `search waits 400 ms after typing (debounce)`.

## Planned (next milestones)
- Approve new volunteer accounts
- Save the photo journal (photos need to be copied into the app folder)

## Screenshots
| Feed (light) | Booking: day + time | Dog details (Hero) |
|---|---|---|
| ![Feed](screenshots/home.png) | ![Booking](screenshots/booking.png) | ![Details](screenshots/details.png) |

| Rewards — shelter | Rewards — REST API | Cart |
|---|---|---|
| ![Shelter rewards](screenshots/rewards_shelter.png) | ![API rewards](screenshots/rewards_api.png) | ![Cart](screenshots/cart.png) |

| Feed (dark) | Profile (dark theme switch) | Staff screen |
|---|---|---|
| ![Feed dark](screenshots/home_dark.png) | ![Profile dark](screenshots/profile_dark.png) | ![Staff](screenshots/staff_dark.png) |

## Dependencies
| Package | Why it is used |
|---|---|
| `flutter_bloc` | Global state: BLoC / Cubit, `BlocProvider`, `context.watch` / `context.read` |
| `equatable` | Value equality for states and events (no extra rebuilds) |
| `http` | REST API calls to `fakestoreapi.com` (Rewards shop) |
| `shared_preferences` | Local storage: theme, favorites, walks, Paw Points, cart |
| `image_picker` | Camera / gallery photo for the walk journal |
| `geolocator` | GPS location and distance to the shelter |
| `permission_handler` | Runtime camera / location permissions |
| `cupertino_icons` | iOS-style icons |
| `flutter_lints` (dev) | Recommended lint rules (`flutter analyze`) |
| `flutter_test` (dev) | Unit and widget tests (`flutter test`) |

## Project structure
Files are grouped **by feature** (blocs) and **by who uses the screen**
(screens), so it is easy to find everything about one part of the app.
```
lib/
├── main.dart                 # loads storage + theme, then runApp()
├── blocs/                    # state management (flutter_bloc)
│   ├── auth/                 # AuthCubit, AuthState (login, roles)
│   ├── walks/                # WalksBloc, events, states (booking rules)
│   ├── points/               # PointsCubit, PointsState (Paw Points)
│   ├── cart/                 # CartBloc, events, state (rewards cart)
│   ├── favorites/            # FavoritesCubit
│   ├── diary/                # DiaryCubit (photo journal)
│   └── theme/                # ThemeCubit (light / dark)
├── models/                   # Dog, Shelter, Product, Reward, DiaryEntry
├── screens/
│   ├── auth/                 # Login, Register
│   ├── volunteer/            # Main (tabs), Home, Dog details, My Walks,
│   │                         # Favorites, Profile
│   ├── staff/                # Staff screen (confirm walks)
│   └── shop/                 # Rewards, Product detail, Cart
├── services/                 # ProductService (REST), StorageService (disk),
│                             # LocationService (GPS), MediaService (camera)
├── theme/                    # AppColors, AppTheme (light + dark)
├── utils/                    # Formatters (date, coordinates, distance)
└── widgets/                  # DogCard, DogGridCard, DogImage, ProductImage,
                              # PawBottomNav, ZoneChip, CartBadgeButton
assets/images/                # Dog photos
```

## Run
```
flutter pub get
flutter run
flutter test   # business rules, kill-and-restart storage, debounce search
```

## Author
Dina Kuralbay
