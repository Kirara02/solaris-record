import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/challenges/domain/challenge_models.dart';
import '../../features/challenges/presentation/bestiary_screen.dart';
import '../../features/challenges/presentation/challenges_screen.dart';
import '../../features/challenges/presentation/matrix_screen.dart';
import '../../features/challenges/presentation/monster_screen.dart';
import '../../features/challenges/presentation/tower_screen.dart';
import '../../features/challenges/presentation/whiwa_screen.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/guide/domain/guide_entry.dart';
import '../../features/guide/presentation/guide_detail_screen.dart';
import '../../features/guide/presentation/guide_screen.dart';
import '../../features/import/share_intent.dart';
import '../../features/redeem/presentation/redeem_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/appearance_screen.dart';
import '../../features/settings/presentation/data_screen.dart';
import '../../features/settings/presentation/logs_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/stats/presentation/stats_screen.dart';
import '../../features/story/presentation/story_reader_screen.dart';
import '../../features/story/presentation/story_screen.dart';
import '../../features/team/presentation/team_screen.dart';
import '../../features/update/presentation/update_startup_check.dart';
import '../theme/mornye_icons.dart';
import '../theme/mornye_theme.dart';
import 'app_page.dart';
import 'app_routes.dart';

export 'app_routes.dart';

part 'app_router.g.dart';

// Pages are built with the widgets-level NoTransitionPage so routing doesn't
// depend on flutter/material's page transitions (the app uses material_ui).
Page<void> _page(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

// Sub-pages push the way the active style does (see [AppPage]).
Page<void> _subPage(GoRouterState state, Widget child) =>
    AppPage(key: state.pageKey, child: child);

/// An enemy's detail, below the tool it was opened from. The tile that opened
/// it can pass the enemy as `extra` to title the page while it loads.
GoRoute _monsterRoute() => GoRoute(
  path: 'monster/:id',
  pageBuilder: (c, s) {
    final id = int.tryParse(s.pathParameters['id'] ?? '');
    if (id == null) return _page(s, const _NotFound());
    final extra = s.extra;
    return _subPage(
      s,
      MonsterScreen(id: id, preview: extra is ChallengeMonster ? extra : null),
    );
  },
);

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  // One key per router: a shared one would collide across app instances.
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.convene,
    redirect: (context, state) => movedRoute(state.uri),
    errorPageBuilder: (context, state) => _page(state, const _NotFound()),
    routes: [
      GoRoute(
        path: '/item/:kind/:id',
        parentNavigatorKey: rootKey,
        pageBuilder: (c, s) {
          final kind = GuideKind.values.asNameMap()[s.pathParameters['kind']];
          final id = int.tryParse(s.pathParameters['id'] ?? '');
          if (kind == null || kind == GuideKind.echo || id == null) {
            return _page(s, const _NotFound());
          }
          return _subPage(s, GuideDetailScreen(kind: kind, id: id));
        },
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, shell) => _page(
          state,
          ShareIntentListener(
            child: UpdateStartupCheck(
              child: AppShell(navigationShell: shell, location: state.uri.path),
            ),
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.convene,
                pageBuilder: (c, s) => _page(s, const StatsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.challenges,
                pageBuilder: (c, s) => _page(s, const ChallengesScreen()),
                routes: [
                  GoRoute(
                    path: 'tower',
                    pageBuilder: (c, s) => _subPage(s, const TowerScreen()),
                    routes: [_monsterRoute()],
                  ),
                  GoRoute(
                    path: 'whiwa',
                    pageBuilder: (c, s) => _subPage(s, const WhiwaScreen()),
                    routes: [_monsterRoute()],
                  ),
                  GoRoute(
                    path: 'matrix',
                    pageBuilder: (c, s) => _subPage(s, const MatrixScreen()),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                pageBuilder: (c, s) => _page(s, const ExploreScreen()),
                routes: [
                  GoRoute(
                    path: 'guide',
                    pageBuilder: (c, s) => _subPage(s, const GuideScreen()),
                    routes: [
                      GoRoute(
                        path: ':kind/:id',
                        pageBuilder: (c, s) {
                          final kind = GuideKind.values
                              .asNameMap()[s.pathParameters['kind']];
                          final id = int.tryParse(s.pathParameters['id'] ?? '');
                          if (kind == null || id == null) {
                            return _page(s, const _NotFound());
                          }
                          return _subPage(
                            s,
                            GuideDetailScreen(kind: kind, id: id),
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'team',
                    pageBuilder: (c, s) => _subPage(s, const TeamScreen()),
                  ),
                  GoRoute(
                    path: 'story',
                    pageBuilder: (c, s) => _subPage(s, const StoryScreen()),
                    routes: [
                      GoRoute(
                        path: ':id',
                        pageBuilder: (c, s) {
                          final id = int.tryParse(s.pathParameters['id'] ?? '');
                          if (id == null) return _page(s, const _NotFound());
                          return _subPage(s, StoryReaderScreen(id: id));
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'bestiary',
                    pageBuilder: (c, s) => _subPage(s, const BestiaryScreen()),
                    routes: [_monsterRoute()],
                  ),
                  GoRoute(
                    path: 'redeem',
                    pageBuilder: (c, s) => _subPage(s, const RedeemScreen()),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                pageBuilder: (c, s) => _page(
                  s,
                  const MornyeSettingsTheme(child: SettingsScreen()),
                ),
                routes: [
                  GoRoute(
                    path: 'appearance',
                    pageBuilder: (c, s) => _subPage(
                      s,
                      const MornyeSettingsTheme(child: AppearanceScreen()),
                    ),
                  ),
                  GoRoute(
                    path: 'accounts',
                    pageBuilder: (c, s) => _subPage(
                      s,
                      const MornyeSettingsTheme(child: AccountsScreen()),
                    ),
                  ),
                  GoRoute(
                    path: 'data',
                    pageBuilder: (c, s) => _subPage(
                      s,
                      const MornyeSettingsTheme(child: DataScreen()),
                    ),
                    routes: [
                      GoRoute(
                        path: 'logs',
                        pageBuilder: (c, s) => _subPage(
                          s,
                          const MornyeSettingsTheme(child: LogsScreen()),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'about',
                    pageBuilder: (c, s) => _subPage(
                      s,
                      const MornyeSettingsTheme(child: AboutScreen()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => context.go(AppRoutes.convene),
        child: const AdaptiveIcon(Icons.home),
      ),
    ),
  );
}
