import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solaris_record_app/src/data/providers.dart';
import 'package:solaris_record_app/src/features/info/data/url_opener.dart';
import 'package:solaris_record_app/src/features/update/domain/update_channel.dart';
import 'package:solaris_record_app/src/features/update/domain/web_channel.dart';
import 'package:solaris_record_app/src/features/update/presentation/web_channel_section.dart';
import 'package:solaris_record_app/src/features/update/web_channel_providers.dart';
import 'package:solaris_record_app/src/shared/routing/app_router.dart';

import '../../support/app_harness.dart';

class _Opener implements UrlOpener {
  final here = <Uri>[];

  @override
  Future<bool> open(Uri uri) async => false;

  @override
  Future<bool> openHere(Uri uri) async {
    here.add(uri);
    return true;
  }
}

void main() {
  test('only a web build made for a channel has one', () {
    expect(webChannelOf(isWeb: false, define: 'nightly'), isNull);
    expect(webChannelOf(isWeb: true, define: ''), isNull);
    expect(webChannelOf(isWeb: true, define: 'stable'), UpdateChannel.stable);
    expect(webChannelOf(isWeb: true, define: 'nightly'), UpdateChannel.nightly);
  });

  testWidgets('native: About has no channel switch', (tester) async {
    final router = await pumpApp(tester, size: const Size(412, 915));
    router.go(AppRoutes.about);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(WebChannelSection.switchKey), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('web: switching warns first, then opens the other site', (
    tester,
  ) async {
    final opener = _Opener();
    final router = await pumpApp(
      tester,
      size: const Size(412, 915),
      extraOverrides: [
        webChannelProvider.overrideWithValue(UpdateChannel.nightly),
        urlOpenerProvider.overrideWithValue(opener),
      ],
    );
    router.go(AppRoutes.about);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("You're using the Nightly build"), findsOneWidget);

    await tester.ensureVisible(find.byKey(WebChannelSection.switchKey));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(WebChannelSection.switchKey));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining("your records don't move"), findsOneWidget);
    expect(find.text('Export backup'), findsOneWidget);
    expect(opener.here, isEmpty);

    await tester.tap(find.text('Open'));
    await tester.pump(const Duration(seconds: 1));
    expect(opener.here, [Uri.parse(webChannelUrl(UpdateChannel.stable))]);
    await disposeApp(tester);
  });
}
