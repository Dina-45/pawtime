import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/auth/auth_cubit.dart';
import 'package:pawtime/blocs/auth/auth_state.dart';
import 'package:pawtime/blocs/diary/diary_cubit.dart';
import 'package:pawtime/blocs/points/points_cubit.dart';
import 'package:pawtime/blocs/points/points_state.dart';
import 'package:pawtime/blocs/theme/theme_cubit.dart';
import 'package:pawtime/theme/app_colors.dart';
import 'package:pawtime/screens/auth/login_screen.dart';
import 'package:pawtime/screens/shop/rewards_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
    final name = auth is AuthSuccess ? auth.name : 'Guest';
    final points = context.watch<PointsCubit>().state;
    final photoReports = context.watch<DiaryCubit>().state.length;
    final isDark = context.watch<ThemeCubit>().isDark;

    final level = points.level;
    final next = level.next;
    final dogsWalked = points.history
        .where((t) => t.walkId != null)
        .map((t) => t.title)
        .toSet()
        .length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.blue,
                child: Text(
                  name.isNotEmpty ? name[0] : '?',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'Volunteer since Oct 2026',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: Icon(
                Icons.verified,
                size: 18,
                color: AppColors.text(context),
              ),
              label: Text(level.name),
              backgroundColor: AppColors.card(context),
              side: BorderSide.none,
              labelStyle: TextStyle(color: AppColors.text(context)),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paw Points',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  '${points.balance}',
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: points.levelProgress,
                    minHeight: 8,
                    color: AppColors.navy,
                    backgroundColor: Colors.white54,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  next == null
                      ? 'Level: ${level.name} · top level'
                      : 'Level: ${level.name} · ${next - points.totalEarned} pts to the next level',
                  style: const TextStyle(fontSize: 12, color: AppColors.navy),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  value: '${points.confirmedWalks}',
                  label: 'walks',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(value: '$dogsWalked', label: 'dogs'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  value: '$photoReports',
                  label: 'photo reports',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Paw Points history',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...points.history.map((t) => _HistoryTile(tx: t)),
          const SizedBox(height: 8),
          // watch -> the switch redraws; read -> only call the method on tap
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
            title: const Text('Dark theme'),
            subtitle: const Text('Saved on this device'),
            value: isDark,
            onChanged: (_) => context.read<ThemeCubit>().toggle(),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent(context),
                foregroundColor: AppColors.onAccent(context),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RewardsScreen()),
              ),
              icon: const Icon(Icons.card_giftcard),
              label: const Text('Rewards shop'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.text(context),
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final PointsTransaction tx;

  const _HistoryTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final earned = tx.amount > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text(context),
                  ),
                ),
                Text(
                  tx.subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: earned ? AppColors.lime : const Color(0xFFF7C6D9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              earned ? '+${tx.amount}' : '${tx.amount}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
