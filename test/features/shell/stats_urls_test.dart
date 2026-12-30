import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solaris_record_app/src/data/database.dart';
import 'package:solaris_record_app/src/features/stats/domain/pool_type.dart';
import 'package:solaris_record_app/src/features/stats/pool_selection.dart';
import 'package:solaris_record_app/src/features/stats/presentation/stats_screen.dart';
import 'package:solaris_record_app/src/shared/routing/app_routes.dart';
import 'package:solaris_record_app/src/shared/widgets/crossed_swords_icon.dart';

import '../../support/app_harness.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

String path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

PoolType? selected(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(StatsScreen, skipOffstage: false)),
).read(selectedPoolProvider);

/// What the platform sends for the browser's back and forward.
Future<void> browse(WidgetTester tester, GoRouter router, String to) async {
  await router.routeInformationProvider.didPushRouteInformation(
    RouteInformation(uri: Uri.parse(to)),
  );
  await settle(tester);
}

/// The app with one account, so the stats screen shows its selector.
Future<GoRouter> pumpWithAccount(WidgetTester tester, Size size) async {
  late AppDatabase database;
  final router = await pumpApp(
    tester,
    size: size,
    onDatabase: (db) => database = db,
  );
  await tester.runAsync(() async {
    await database
        .into(database.accounts)
        .insert(AccountsCompanion.insert(uid: '100', serverId: 's'));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await settle(tester);
  return router;
}

void main() {
  test('every pull type has its own readable slug', () {
    expect(
      AppRoutes.pool(PoolType.featuredResonator),
      '/convene/featured-resonator',
    );
    for (final pool in PoolType.values) {
      expect(PoolType.fromSlug(pool.slug), pool);
    }
  });

  test('paths that name no screen are redirected', () {
    String? to(String path) =>
        statsRedirect(Uri.parse(path), PoolType.standardWeapon);
    expect(to('/'), '/overview');
    expect(to('/convene'), '/convene/standard-weapon');
    expect(to('/convene/nope'), '/convene/standard-weapon');
    expect(to('/overview'), isNull);
    expect(to('/convene/beginner'), isNull);
    expect(to('/settings'), isNull);
  });

  testWidgets('phone: the tabs and chips change the URL', (tester) async {
    final router = await pumpWithAccount(tester, const Size(412, 915));
    expect(path(router), '/overview');
    final screen = tester.element(find.byType(StatsScreen));

    await tester.tap(find.byIcon(Icons.insights_outlined));
    await settle(tester);
    expect(path(router), '/convene/featured-resonator');
    expect(selected(tester), PoolType.featuredResonator);

    await tester.ensureVisible(find.text('Featured Weapon'));
    await settle(tester);
    await tester.tap(find.text('Featured Weapon'));
    await settle(tester);
    expect(path(router), '/convene/featured-weapon');
    // The same screen, not a new one per URL.
    expect(tester.element(find.byType(StatsScreen)), same(screen));

    // The Convene tab reopens the last pull type after another tab.
    await tester.tap(find.byType(CrossedSwordsIcon));
    await settle(tester);
    expect(path(router), AppRoutes.challenges);
    expect(selected(tester), PoolType.featuredWeapon);
    await tester.tap(find.byIcon(Icons.insights_outlined));
    await settle(tester);
    expect(path(router), '/convene/featured-weapon');

    await tester.tap(find.byIcon(Icons.dashboard_outlined));
    await settle(tester);
    expect(path(router), '/overview');
    expect(selected(tester), isNull);
    await disposeApp(tester);
  });

  testWidgets('a link, back and forward select the view', (tester) async {
    final router = await pumpWithAccount(tester, const Size(412, 915));
    router.go('/convene/standard-resonator');
    await settle(tester);
    expect(selected(tester), PoolType.standardResonator);

    await browse(tester, router, '/overview');
    expect(selected(tester), isNull);
    await browse(tester, router, '/convene/standard-resonator');
    expect(selected(tester), PoolType.standardResonator);

    await browse(tester, router, '/convene/nope');
    expect(path(router), '/convene/standard-resonator');
    await browse(tester, router, '/');
    expect(path(router), '/overview');
    await disposeApp(tester);
  });

  testWidgets('wide: the sidebar changes the URL', (tester) async {
    final router = await pumpWithAccount(tester, const Size(1360, 860));
    Finder inRail(String text) => find.descendant(
      of: find.byType(M3ENavigationRail),
      matching: find.text(text),
    );
    await tester.tap(find.byKey(const ValueKey('rail-pool-group-header')));
    await settle(tester);

    await tester.tap(inRail('Featured Weapon'));
    await settle(tester);
    expect(path(router), '/convene/featured-weapon');
    expect(selected(tester), PoolType.featuredWeapon);

    await tester.tap(inRail('Overview'));
    await settle(tester);
    expect(path(router), '/overview');
    expect(selected(tester), isNull);
    await disposeApp(tester);
  });
}
