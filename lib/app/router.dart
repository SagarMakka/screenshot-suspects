import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/models/game_models.dart';
import '../features/achievements/achievements_screen.dart';
import '../features/archive/archive_screen.dart';
import '../features/case_player/case_player_screen.dart';
import '../features/home/home_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/results/result_screen.dart';
import '../features/settings/settings_screen.dart';

GoRouter createRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => _page(state, const HomeScreen()),
      ),
      GoRoute(
        path: '/case',
        pageBuilder: (context, state) => _page(state, const CasePlayerScreen()),
      ),
      GoRoute(
        path: '/result',
        pageBuilder: (context, state) => _page(
          state,
          ResultScreen(result: state.extra is CaseResult ? state.extra as CaseResult : null),
        ),
      ),
      GoRoute(
        path: '/archive',
        pageBuilder: (context, state) => _page(state, const ArchiveScreen()),
      ),
      GoRoute(
        path: '/achievements',
        pageBuilder: (context, state) => _page(state, const AchievementsScreen()),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => _page(state, const ProfileScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => _page(state, const SettingsScreen()),
      ),
    ],
  );
}

CustomTransitionPage<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
