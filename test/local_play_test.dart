import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:avalon_shadow_council/core/theme.dart';
import 'package:avalon_shadow_council/features/home/local_play_screen.dart';

void main() {
  testWidgets('5–10 player setup fits landscape screens without scrolling',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding =
        const FakeViewPadding(left: 59, right: 59, bottom: 21);
    addTearDown(tester.view.reset);
    for (final size in [
      const Size(667, 320),
      const Size(844, 390),
      const Size(932, 430)
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
          MaterialApp(theme: AvalonTheme.dark, home: const LocalPlayScreen()));
      for (var count = 5; count <= 10; count++) {
        await tester.tap(find.byKey(ValueKey('playerCount$count')));
        await tester.pumpAndSettle();
        for (var i = 0; i < count; i++) {
          expect(find.byKey(ValueKey('playerName$i')).hitTestable(),
              findsOneWidget);
        }
        expect(find.text('開始遊戲').hitTestable(), findsOneWidget);
        expect(find.byKey(const ValueKey('role奧伯倫')).hitTestable(),
            findsOneWidget);
        expect(find.byType(Scrollable), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
      'role capacity disables start and recovers when the player count grows',
      (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(theme: AvalonTheme.dark, home: const LocalPlayScreen()));
    // the 5-player preset already has Morgana
    await tester.tap(find.byKey(const ValueKey('role莫德雷德')));
    await tester.tap(find.byKey(const ValueKey('role奧伯倫')));
    await tester.pumpAndSettle();
    expect(find.text('邪惡角色超過本局邪惡陣營名額'), findsOneWidget);
    ElevatedButton start() => tester
        .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '開始遊戲'));
    expect(start().onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('playerCount10')));
    await tester.pumpAndSettle();
    expect(start().onPressed, isNotNull);
    expect(find.text('邪惡角色超過本局邪惡陣營名額'), findsNothing);
  });

  testWidgets('tapping the player count already chosen keeps the roles set',
      (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(theme: AvalonTheme.dark, home: const LocalPlayScreen()));
    // roles changed by hand (too many evil ones for five, on purpose: it
    // shows on screen)
    await tester.tap(find.byKey(const ValueKey('role莫德雷德')));
    await tester.tap(find.byKey(const ValueKey('role奧伯倫')));
    await tester.pumpAndSettle();
    expect(find.text('邪惡角色超過本局邪惡陣營名額'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('playerCount5')));
    await tester.pumpAndSettle();
    expect(find.text('邪惡角色超過本局邪惡陣營名額'), findsOneWidget,
        reason: 'the same count again: nothing is reset');
    // another count still brings its own roles
    await tester.tap(find.byKey(const ValueKey('playerCount6')));
    await tester.pumpAndSettle();
    expect(find.text('邪惡角色超過本局邪惡陣營名額'), findsNothing);
  });

  testWidgets('the setup last started comes back next time', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(theme: AvalonTheme.dark, home: const LocalPlayScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('playerCount8')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('role派西維爾')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('開始遊戲'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final saved = (await SharedPreferences.getInstance())
        .getString('setup.local.v1');
    expect(saved, contains('"players":8'));
    expect(saved, isNot(contains('派西維爾')));
    // a fresh visit to the setup page
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
        theme: AvalonTheme.dark, home: LocalPlayScreen(key: UniqueKey())));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('playerName7')), findsOneWidget);
    expect(find.byKey(const ValueKey('playerName8')), findsNothing);
    // the solo setup keeps its own
    await tester.pumpWidget(MaterialApp(
        theme: AvalonTheme.dark,
        home: LocalPlayScreen(key: UniqueKey(), solo: true)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('playerName7')), findsNothing);
  });
}
