import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/walks/walks_bloc.dart';
import 'package:pawtime/blocs/walks/walks_event.dart';
import 'package:pawtime/blocs/walks/walks_state.dart';
import 'package:pawtime/models/dog.dart';
import 'package:pawtime/theme/app_colors.dart';
import 'package:pawtime/utils/formatters.dart';
import 'package:pawtime/widgets/dog_image.dart';

class DogDetailsScreen extends StatefulWidget {
  final Dog dog;

  const DogDetailsScreen({super.key, required this.dog});

  @override
  State<DogDetailsScreen> createState() => _DogDetailsScreenState();
}

class _DogDetailsScreenState extends State<DogDetailsScreen> {
  static const _slots = [
    '09:00',
    '10:30',
    '12:00',
    '13:30',
    '15:00',
    '16:30',
    '18:00',
  ];
  static const _daysAhead = 7; // you can book up to a week ahead

  // Only the chosen day / time is local UI state.
  // The booking itself is in WalksBloc.
  DateTime _day = dateOnly(DateTime.now());
  String? _selectedSlot;

  List<DateTime> get _days {
    final today = dateOnly(DateTime.now());
    return List.generate(
      _daysAhead,
      (i) => DateTime(today.year, today.month, today.day + i),
    );
  }

  // A slot earlier than "now" cannot be booked for today.
  bool _isPast(String slot) {
    final now = DateTime.now();
    if (dateOnly(now) != _day) return false;
    final parts = slot.split(':');
    final time = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    return !time.isAfter(now);
  }

  @override
  void initState() {
    super.initState();
    // Start on the first day that is still free (and has time left today)
    final walks = context.read<WalksBloc>().state;
    for (final day in _days) {
      _day = day;
      final dayFree = walks.walkOn(day) == null;
      final hasTimeLeft = _slots.any((slot) => !_isPast(slot));
      if (dayFree && hasTimeLeft) break;
    }
    if (walks.walkOn(_day) != null) _day = _days.first;
  }

  void _book() {
    final slot = _selectedSlot;
    if (slot == null) return;
    context.read<WalksBloc>().add(
      BookWalkEvent(dogName: widget.dog.name, slot: slot, date: _day),
    );
  }

  void _cancel() {
    context.read<WalksBloc>().add(CancelWalkEvent(widget.dog.name));
    setState(() => _selectedSlot = null);
  }

  void _snack(String text, {Color? color}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final dog = widget.dog;
    final imageHeight = MediaQuery.of(context).size.height * 0.38;

    return BlocConsumer<WalksBloc, WalksState>(
      // React only to: an error, or THIS dog becoming booked
      listenWhen: (prev, curr) =>
          curr.error != null ||
          (prev.activeFor(dog.name) == null &&
              curr.activeFor(dog.name) != null),
      listener: (context, state) {
        if (state.error != null) {
          _snack(state.error!, color: Colors.red);
        } else {
          final b = state.activeFor(dog.name)!;
          _snack(
            'Walk with ${dog.name} booked: ${formatDay(b.date)} at ${b.slot}! '
            'Staff will confirm your visit at the shelter.',
          );
        }
      },
      builder: (context, state) {
        final booking = state.activeFor(dog.name);
        final booked = booking != null;
        // If this dog is booked, show the day of that booking
        final shownDay = booking != null ? dateOnly(booking.date) : _day;
        // Rule "one dog per day": another dog is already booked that day
        final otherWalk = booked ? null : state.walkOn(shownDay);
        final busyWithOther = otherWalk != null;
        final shownSlot = booking?.slot ?? _selectedSlot;

        String buttonText;
        if (booking != null) {
          buttonText = booking.status == WalkStatus.booked
              ? 'Booked: ${formatDay(booking.date)} at ${booking.slot}'
              : '${booking.slot} · ${booking.status.label}';
        } else if (otherWalk != null) {
          buttonText = 'Busy that day · pick another day';
        } else if (_selectedSlot == null) {
          buttonText = 'Choose a time';
        } else {
          buttonText = 'Book ${formatDay(_day)} at $_selectedSlot';
        }

        final canBook = !booked && !busyWithOther && _selectedSlot != null;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              dog.name,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(32),
                            ),
                            child: DogImage(
                              dog: dog,
                              width: double.infinity,
                              height: imageHeight,
                              iconSize: 80,
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                dog.age,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dog.name,
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${dog.breed} · ${dog.age} · Energy: ${dog.energy}',
                              style: const TextStyle(color: AppColors.muted),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: dog.tags
                                  .map(
                                    (t) => Chip(
                                      label: Text(t),
                                      backgroundColor: AppColors.card(context),
                                      side: BorderSide.none,
                                      labelStyle: TextStyle(
                                        color: AppColors.text(context),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              dog.description,
                              style: const TextStyle(height: 1.4),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Good to know',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.card(context),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: DefaultTextStyle.merge(
                                style: TextStyle(color: AppColors.text(context)),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('• One dog per day'),
                                    SizedBox(height: 4),
                                    Text('• Book up to 7 days ahead'),
                                    SizedBox(height: 4),
                                    Text(
                                      '• Staff approval required before the walk',
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      '• Walks only near the shelter (1 km)',
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      '• After the walk, send a photo report in "My Walks"',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Pick a day',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 64,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _days.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, i) {
                                  final day = _days[i];
                                  final selected = day == shownDay;
                                  final hasWalk = state.walkOn(day) != null;
                                  return _DayChip(
                                    day: day,
                                    selected: selected,
                                    hasWalk: hasWalk,
                                    onTap: booked
                                        ? null
                                        : () => setState(() {
                                            _day = day;
                                            _selectedSlot = null;
                                          }),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Pick a time',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (booking != null)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'You have booked this dog.',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                              )
                            else if (otherWalk != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  otherWalk.dogName == dog.name
                                      ? 'You already walked ${dog.name} '
                                            '${formatDay(shownDay)} at '
                                            '${otherWalk.slot}. Pick another day.'
                                      : 'One dog per day: you already walk '
                                            '${otherWalk.dogName} '
                                            '${formatDay(shownDay)} at '
                                            '${otherWalk.slot}. Pick another day.',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _slots.map((slot) {
                                final selected = slot == shownSlot;
                                final locked =
                                    booked || busyWithOther || _isPast(slot);
                                return GestureDetector(
                                  onTap: locked
                                      ? null
                                      : () => setState(
                                          () => _selectedSlot = slot,
                                        ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.accent(context)
                                          : (locked
                                                ? AppColors.disabled(context)
                                                : AppColors.card(context)),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Text(
                                      slot,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? AppColors.onAccent(context)
                                            : (locked
                                                  ? AppColors.muted
                                                  : AppColors.text(context)),
                                        decoration:
                                            !selected && _isPast(slot)
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            if (booking != null && booking.canCancel) ...[
                              const SizedBox(height: 12),
                              TextButton.icon(
                                onPressed: _cancel,
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  'Cancel booking',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent(context),
                        foregroundColor: AppColors.onAccent(context),
                        disabledBackgroundColor: AppColors.disabled(context),
                        disabledForegroundColor: AppColors.muted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      onPressed: canBook ? _book : null,
                      child: Text(
                        buttonText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// One day in the "Pick a day" row: weekday on top, date number below.
class _DayChip extends StatelessWidget {
  final DateTime day;
  final bool selected;
  final bool hasWalk; // the volunteer already has a walk that day
  final VoidCallback? onTap;

  const _DayChip({
    required this.day,
    required this.selected,
    required this.hasWalk,
    required this.onTap,
  });

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final isToday = dateOnly(DateTime.now()) == day;
    final fg = selected ? AppColors.onAccent(context) : AppColors.text(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 56,
        decoration: BoxDecoration(
          color: selected ? AppColors.accent(context) : AppColors.card(context),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isToday ? 'Today' : _weekdays[day.weekday - 1],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? fg : AppColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            // Small dot = you already have a walk this day
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(top: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasWalk
                    ? (selected ? fg : AppColors.lime)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
