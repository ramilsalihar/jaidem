// Walks the main 1.4.10 screens and prints `SHOT:<name>` at each stop, so a
// wrapper script can capture the simulator with `xcrun simctl io screenshot`.
//
// flutter test integration_test/screenshots_test.dart -d <simulator> \
//   --dart-define=SCREENSHOTS=true --dart-define=LOGIN=... --dart-define=PASSWORD=...
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jaidem/main.dart' as app;

const _login = String.fromEnvironment('LOGIN');
const _password = String.fromEnvironment('PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester, [int seconds = 4]) async {
    for (var i = 0; i < seconds * 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester, 2);
    // ignore: avoid_print
    print('SHOT:$name');
    await Future<void>.delayed(const Duration(seconds: 3));
  }

  Future<bool> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    if (finder.evaluate().isEmpty) return false;
    await tester.tap(finder.last, warnIfMissed: false);
    await settle(tester);
    return true;
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  testWidgets('screenshots', (tester) async {
    app.main();
    await settle(tester, 8);

    if (find.byType(TextFormField).evaluate().length >= 2) {
      await shot(tester, '01-login');
      await tester.enterText(find.byType(TextFormField).at(0), _login);
      await tester.enterText(find.byType(TextFormField).at(1), _password);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester, 1);
      await tester.tap(find.byType(ElevatedButton).last, warnIfMissed: false);
      await settle(tester, 10);
    }
    await shot(tester, '02-members');

    final badge = find.textContaining('Агым');
    if (badge.evaluate().isNotEmpty) {
      await tester.tap(badge.first, warnIfMissed: false);
      await settle(tester, 6);
      await shot(tester, '03-member-detail');
      await back(tester);
    }

    await tapText(tester, 'Долбоорлор');
    await shot(tester, '04-projects');

    for (final project in const String.fromEnvironment('ONLY_MEDIA').isEmpty ? ['Бизнес проект', 'Медиа проект'] : ['Медиа проект']) {
      if (!await tapText(tester, project)) continue;
      final slug = project.startsWith('Бизнес') ? 'business' : 'media';
      await tapText(tester, 'Команда');
      await shot(tester, '05-$slug-team');
      for (final (tab, name) in [
        ('Долбоорлор', 'initiatives'),
        ('Жаңылыктар', 'news'),
        ('Байланышуу', 'contacts'),
      ]) {
        if (await tapText(tester, tab)) await shot(tester, '05-$slug-$name');
      }
      await back(tester);
    }

    if (await tapText(tester, 'Профиль')) await shot(tester, '06-profile');
  });
}
