import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/auth/auth_cubit.dart';
import 'package:pawtime/blocs/auth/auth_state.dart';
import 'package:pawtime/blocs/diary/diary_cubit.dart';
import 'package:pawtime/blocs/points/points_cubit.dart';
import 'package:pawtime/blocs/walks/walks_bloc.dart';
import 'package:pawtime/blocs/walks/walks_event.dart';
import 'package:pawtime/blocs/walks/walks_state.dart';
import 'package:pawtime/models/diary_entry.dart';
import 'package:pawtime/models/dog.dart';
import 'package:pawtime/models/shelter.dart';
import 'package:pawtime/theme/app_colors.dart';
import 'package:pawtime/utils/formatters.dart';
import 'package:pawtime/widgets/dog_image.dart';
import 'package:pawtime/widgets/zone_chip.dart';
import 'package:pawtime/screens/auth/login_screen.dart';

// Shelter staff side of the app.
// Staff sees walk reports (photo + GPS from LW13) and confirms or rejects them.
// Only a confirmed walk gives the volunteer Paw Points.
class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  void _logout(BuildContext context) {
    context.read<AuthCubit>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final name = auth is AuthSuccess ? auth.name : 'Staff';
    final walks = context.watch<WalksBloc>().state;
    final diary = context.watch<DiaryCubit>().state;

    final toReview = walks.withStatus(WalkStatus.reported);
    final booked = walks.withStatus(WalkStatus.booked);
    final done = walks.bookings
        .where(
          (b) =>
              b.status == WalkStatus.confirmed ||
              b.status == WalkStatus.rejected,
        )
        .toList();

    final confirmed = walks.withStatus(WalkStatus.confirmed).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Shelter staff',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _SummaryCard(
            name: name,
            toReview: toReview.length,
            booked: booked.length,
            confirmed: confirmed,
          ),
          const SizedBox(height: 16),
          const _HowItWorks(),
          const SizedBox(height: 24),
          _Section(
            icon: Icons.mark_email_unread_outlined,
            title: 'Reports to review',
            count: toReview.length,
            highlight: toReview.isNotEmpty,
          ),
          if (toReview.isEmpty)
            const _Empty(
              icon: Icons.photo_camera_outlined,
              title: 'No reports yet',
              text:
                  'A report appears here when a volunteer saves '
                  'a walk photo in "My Walks".',
            )
          else
            ...toReview.map(
              (w) =>
                  _ReportCard(walk: w, photo: _latestPhoto(diary, w.dogName)),
            ),
          const SizedBox(height: 24),
          _Section(
            icon: Icons.event_available,
            title: 'Booked walks',
            count: booked.length,
          ),
          if (booked.isEmpty)
            const _Empty(
              icon: Icons.pets,
              title: 'No bookings',
              text: 'Volunteers book a dog and a time slot in the Feed.',
            )
          else
            ...booked.map((w) => _WalkTile(walk: w)),
          const SizedBox(height: 24),
          _Section(
            icon: Icons.fact_check_outlined,
            title: 'Reviewed',
            count: done.length,
          ),
          if (done.isEmpty)
            const _Empty(
              icon: Icons.history,
              title: 'Nothing reviewed yet',
              text:
                  'Each confirmed walk gives the volunteer '
                  '+${PointsCubit.pointsPerWalk} Paw Points.',
            )
          else
            ...done.map((w) => _WalkTile(walk: w)),
        ],
      ),
    );
  }

  // Diary is newest-first, so the first match is the latest photo
  static DiaryEntry? _latestPhoto(List<DiaryEntry> diary, String dogName) {
    for (final e in diary) {
      if (e.dogName == dogName) return e;
    }
    return null;
  }
}

class _ReportCard extends StatelessWidget {
  final WalkBooking walk;
  final DiaryEntry? photo;

  const _ReportCard({required this.walk, required this.photo});

  @override
  Widget build(BuildContext context) {
    final entry = photo;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _DogAvatar(dogName: walk.dogName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      walk.dogName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text(context),
                      ),
                    ),
                    Text(
                      '${formatDay(walk.date)}, ${walk.slot} · check the photo and location',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (entry != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(entry.imagePath),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 180,
                  color: AppColors.chip(context),
                  child: const Center(
                    child: Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '“${entry.caption}”',
              style: TextStyle(color: AppColors.text(context)),
            ),
            Text(
              '${formatCoordinates(entry.latitude, entry.longitude)} · '
              '± ${entry.accuracy.toStringAsFixed(0)} m\n'
              '${formatDateTime(entry.timestamp)}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 6),
            ZoneChip(
              distance: entry.distanceToShelter,
              inZone: entry.distanceToShelter <= Shelter.walkZoneMeters,
            ),
          ] else
            const Text(
              'No photo found for this walk.',
              style: TextStyle(color: AppColors.muted),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: () =>
                      context.read<WalksBloc>().add(RejectWalkEvent(walk.id)),
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent(context),
                    foregroundColor: AppColors.onAccent(context),
                  ),
                  onPressed: () =>
                      context.read<WalksBloc>().add(ConfirmWalkEvent(walk.id)),
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm +${PointsCubit.pointsPerWalk}'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// One booked or reviewed walk: dog photo, name, slot and a status pill.
class _WalkTile extends StatelessWidget {
  final WalkBooking walk;
  const _WalkTile({required this.walk});

  @override
  Widget build(BuildContext context) {
    // Status pill: pastel colors always get navy text
    final (Color pill, Color pillText, IconData icon) = switch (walk.status) {
      WalkStatus.confirmed => (
        AppColors.green,
        AppColors.navy,
        Icons.check_circle,
      ),
      WalkStatus.rejected => (
        const Color(0xFFF7C6D9),
        AppColors.navy,
        Icons.cancel,
      ),
      _ => (AppColors.chip(context), AppColors.text(context), Icons.schedule),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _DogAvatar(dogName: walk.dogName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  walk.dogName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.text(context),
                  ),
                ),
                Text(
                  '${formatDay(walk.date)}, ${walk.slot}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: pill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: pillText),
                const SizedBox(width: 4),
                Text(
                  walk.status == WalkStatus.rejected
                      ? 'Rejected'
                      : walk.status.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: pillText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Small round dog photo (falls back to a paw icon).
class _DogAvatar extends StatelessWidget {
  final String dogName;
  const _DogAvatar({required this.dogName});

  @override
  Widget build(BuildContext context) {
    final dog = findDog(dogName);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 44,
        height: 44,
        child: dog != null
            ? DogImage(dog: dog, width: 44, height: 44, iconSize: 20)
            : Container(
                color: AppColors.chip(context),
                child: const Icon(Icons.pets, color: AppColors.muted),
              ),
      ),
    );
  }
}

// Lime card on top: greeting + three numbers + what to do now.
class _SummaryCard extends StatelessWidget {
  final String name;
  final int toReview;
  final int booked;
  final int confirmed;

  const _SummaryCard({
    required this.name,
    required this.toReview,
    required this.booked,
    required this.confirmed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hi, $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const Row(
            children: [
              Icon(Icons.location_on, size: 14, color: AppColors.navy),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  Shelter.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: AppColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Stat(value: toReview, label: 'to review'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Stat(value: booked, label: 'booked'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Stat(value: confirmed, label: 'confirmed'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            toReview > 0
                ? '👇 $toReview walk report${toReview == 1 ? '' : 's'} '
                      'waiting for your decision'
                : '✨ All caught up — nothing to review right now',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0x8CFFFFFF), // white, 55%
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}

// Explains the staff role in 4 steps.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const _steps = [
    (Icons.event_available, 'Volunteer books a dog'),
    (Icons.photo_camera, 'Sends photo + GPS after the walk'),
    (Icons.fact_check, 'You check and confirm'),
    (Icons.pets, '+30 Paw Points to the volunteer'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How it works',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.text(context),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _steps.length; i++)
                Expanded(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: i == 2
                            ? AppColors.lime
                            : AppColors.chip(context),
                        child: Icon(
                          _steps[i].$1,
                          size: 18,
                          color: i == 2
                              ? AppColors.navy
                              : AppColors.text(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _steps[i].$2,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.25,
                          fontWeight: i == 2
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: AppColors.text(context),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// Section title with an icon and a counter badge.
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final bool highlight;

  const _Section({
    required this.icon,
    required this.title,
    required this.count,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: highlight ? AppColors.lime : AppColors.chip(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: highlight ? AppColors.navy : AppColors.text(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Empty state: icon + short title + what will appear here.
class _Empty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _Empty({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.chip(context),
            child: Icon(icon, size: 20, color: AppColors.muted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
