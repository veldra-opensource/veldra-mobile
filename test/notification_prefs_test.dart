import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veldra_mobile/notifications/notification_prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('les alertes déjà affichées sont retenues', () async {
    final prefs = await NotificationPrefs.load();
    await prefs.addShown(['n:1:2026-12-20 10:00:00', 'c:4:2026-12-20 10:01:00']);
    final again = await NotificationPrefs.load();
    expect(again.shown, ['n:1:2026-12-20 10:00:00', 'c:4:2026-12-20 10:01:00']);
  });

  test('seules les 200 dernières clés sont gardées', () async {
    final prefs = await NotificationPrefs.load();
    await prefs.addShown([for (var i = 0; i < 250; i++) 'n:$i']);
    expect(prefs.shown.length, 200);
    expect(prefs.shown.first, 'n:50');
    expect(prefs.shown.last, 'n:249');
  });

  test('changer de compte oublie les alertes affichées', () async {
    final prefs = await NotificationPrefs.load();
    await prefs.addShown(['n:1']);
    await prefs.resetMarks();
    expect(prefs.shown, isEmpty);
  });
}
