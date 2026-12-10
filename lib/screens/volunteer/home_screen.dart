import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/auth/auth_cubit.dart';
import 'package:pawtime/blocs/auth/auth_state.dart';
import 'package:pawtime/blocs/favorites/favorites_cubit.dart';
import 'package:pawtime/blocs/points/points_cubit.dart';
import 'package:pawtime/blocs/walks/walks_bloc.dart';
import 'package:pawtime/blocs/walks/walks_state.dart';
import 'package:pawtime/models/dog.dart';
import 'package:pawtime/theme/app_colors.dart';
import 'package:pawtime/utils/formatters.dart';
import 'package:pawtime/widgets/dog_card.dart';
import 'package:pawtime/widgets/dog_grid_card.dart';
import 'package:pawtime/widgets/dog_image.dart';
import 'package:pawtime/screens/volunteer/dog_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Local UI state stays in setState: list order, grid/list toggle.
  late List<Dog> _dogs;
  bool _isGrid = false;
  int _arrivalIndex = 0;

  // ---- Search with debounce ----
  // The list is filtered only when the user STOPS typing for 400 ms,
  // not on every key press (fewer rebuilds, no flicker).
  static const _debounceDelay = Duration(milliseconds: 400);
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _dogs = List.of(demoDogs);
  }

  @override
  void dispose() {
    _debounce?.cancel(); // stop the timer, or it fires after the screen is gone
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounce?.cancel(); // a new key press restarts the countdown
    _debounce = Timer(_debounceDelay, () {
      if (!mounted) return;
      setState(() => _query = text.trim().toLowerCase());
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  // Dogs that match the search by name, breed or tag.
  // Matches the START of words: "r" finds "Rocky", not "Labrador".
  // Every typed word must match: "calm lu" finds Luna.
  List<Dog> get _visibleDogs {
    if (_query.isEmpty) return _dogs;
    final queryWords = _query.split(RegExp(r'\s+'));
    return _dogs.where((dog) {
      final dogWords = [dog.name, dog.breed, ...dog.tags]
          .join(' ')
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9]+'));
      return queryWords.every(
        (q) => dogWords.any((word) => word.startsWith(q)),
      );
    }).toList();
  }

  void _openDetails(Dog dog) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DogDetailsScreen(dog: dog)),
    );
  }

  void _showMessage(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _refresh() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    if (_arrivalIndex >= newArrivals.length) {
      _showMessage('No new dogs right now');
      return;
    }

    final newDog = newArrivals[_arrivalIndex];
    setState(() {
      _dogs.insert(0, newDog);
      _arrivalIndex++;
    });
    _showMessage('New dog arrived: ${newDog.name}');
  }

  void _removeDog(Dog dog) {
    final index = _dogs.indexOf(dog);
    if (index == -1) return;
    setState(() => _dogs.removeAt(index));

    _showMessage(
      '${dog.name} hidden from feed',
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () {
          setState(() => _dogs.insert(min(index, _dogs.length), dog));
        },
      ),
    );
  }

  void _resetCatalog() {
    setState(() {
      _dogs = List.of(demoDogs);
      _arrivalIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // watch = rebuild this screen when the state changes
    final favorites = context.watch<FavoritesCubit>().state;
    final walks = context.watch<WalksBloc>().state;
    final auth = context.watch<AuthCubit>().state;
    final name = auth is AuthSuccess ? auth.name : 'Guest';
    final balance = context.watch<PointsCubit>().state.balance;

    final header = _buildHeader(name, favorites.length, balance, walks);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'PawTime',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: _isGrid ? 'Show list' : 'Show grid',
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _dogs.isEmpty
            ? _buildEmptyState(header)
            : (_isGrid
                  ? _buildGrid(header, favorites)
                  : _buildList(header, favorites)),
      ),
    );
  }

  Widget _buildList(Widget header, Set<String> favorites) {
    final dogs = _visibleDogs;
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: max(dogs.length, 1) + 1,
      separatorBuilder: (context, index) {
        if (index == 0) return const SizedBox.shrink();
        return const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Divider(height: 1, color: Colors.black12),
        );
      },
      itemBuilder: (context, index) {
        if (index == 0) return header;
        if (dogs.isEmpty) return _NoResults(query: _query);

        final dog = dogs[index - 1];
        return Dismissible(
          key: ValueKey(dog.name),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.only(right: 24),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.visibility_off,
              color: Colors.white,
              size: 28,
            ),
          ),
          onDismissed: (_) => _removeDog(dog),
          child: DogCard(
            dog: dog,
            isFavorite: favorites.contains(dog.name),
            onFavoriteToggle: () =>
                context.read<FavoritesCubit>().toggle(dog.name),
            onTap: () => _openDetails(dog),
          ),
        );
      },
    );
  }

  Widget _buildGrid(Widget header, Set<String> favorites) {
    final dogs = _visibleDogs;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      children: [
        header,
        if (dogs.isEmpty) _NoResults(query: _query),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: dogs.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) {
            final dog = dogs[index];
            return DogGridCard(
              dog: dog,
              isFavorite: favorites.contains(dog.name),
              onFavoriteToggle: () =>
                  context.read<FavoritesCubit>().toggle(dog.name),
              onTap: () => _openDetails(dog),
              onDelete: () => _removeDog(dog),
            );
          },
        ),
      ],
    );
  }

  Widget _buildEmptyState(Widget header) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      children: [
        header,
        const SizedBox(height: 24),
        const Icon(Icons.pets, size: 72, color: Colors.grey),
        const SizedBox(height: 12),
        const Text(
          'Catalog is Empty',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pull down for new dogs or reset the list',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent(context),
              foregroundColor: AppColors.onAccent(context),
            ),
            onPressed: _resetCatalog,
            icon: const Icon(Icons.restore),
            label: const Text('Reset Catalog'),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    String name,
    int favoritesCount,
    int balance,
    WalksState walks,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Who will you walk today?',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _Pill(
              icon: Icons.favorite,
              iconColor: Colors.red,
              text: '$favoritesCount',
              color: Colors.white,
            ),
            const SizedBox(width: 6),
            _Pill(
              icon: Icons.pets,
              iconColor: AppColors.navy,
              text: '$balance',
              color: AppColors.lime,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _NextWalkCard(walk: walks.nextWalk, onOpen: _openDetails),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: _onSearchChanged,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: AppColors.text(context)),
          decoration: InputDecoration(
            hintText: 'Search by name, breed or trait',
            prefixIcon: const Icon(Icons.search),
            // Rebuilds only the × button while typing (no debounce needed)
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close),
                      onPressed: _clearSearch,
                    ),
            ),
            filled: true,
            fillColor: AppColors.card(context),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _query.isEmpty
              ? 'Dogs waiting for a walk'
              : 'Found ${_visibleDogs.length} for "$_query"',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// Shows the REAL booking from WalksBloc (not demo data any more).
class _NextWalkCard extends StatelessWidget {
  final WalkBooking? walk;
  final void Function(Dog dog) onOpen;

  const _NextWalkCard({required this.walk, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final booking = walk;
    final dog = booking == null ? null : findDog(booking.dogName);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Next walk',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 10),
          if (booking == null || dog == null)
            const Text(
              'No walks booked yet.\nChoose a dog below and pick a day and time.',
              style: TextStyle(color: Colors.white, height: 1.4),
            )
          else ...[
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: DogImage(dog: dog, width: 52, height: 52),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dog.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        booking.status == WalkStatus.booked
                            ? '${formatDay(booking.date)}, ${booking.slot} · 45 min'
                            : '${formatDay(booking.date)}, ${booking.slot} · ${booking.status.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.navy,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => onOpen(dog),
                child: const Text(
                  'View details',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;
  final Color color;

  const _Pill({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

// Shown when the search finds nothing.
class _NoResults extends StatelessWidget {
  final String query;
  const _NoResults({required this.query});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(Icons.search_off, size: 56, color: AppColors.muted),
          const SizedBox(height: 8),
          const Text(
            'No dogs found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Nothing matches "$query". Try a name like "Luna" '
            'or a trait like "calm".',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
