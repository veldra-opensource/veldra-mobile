import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:veldra_mobile/api/models.dart';
import 'package:veldra_mobile/notifications/site_status_checker.dart';

void main() {
  MockClient tracker(int code, String body) => MockClient((r) async {
    expect(r.url.path, '/etat-site');
    return http.Response(body, code);
  });

  test('le tracker annonce le site hors ligne', () async {
    expect(await SiteStatusChecker.fetchStatus(client: tracker(200, '{"status":"offline"}')), 'offline');
  });

  test('le tracker annonce le site en ligne', () async {
    expect(await SiteStatusChecker.fetchStatus(client: tracker(200, '{"status":"online"}')), 'online');
  });

  test('état inconnu ou tracker en panne : on ne conclut rien', () async {
    expect(await SiteStatusChecker.fetchStatus(client: tracker(200, '{"status":"unknown"}')), isNull);
    expect(await SiteStatusChecker.fetchStatus(client: tracker(502, 'Bad gateway')), isNull);
    expect(await SiteStatusChecker.fetchStatus(client: tracker(200, '<html>')), isNull);
  });

  test('seuls les administrateurs sont concernés', () {
    UserProfile user(String role) => UserProfile.fromJson({
      'id': 1,
      'username': 'x',
      'role': {'name': role, 'label': role},
    });
    expect(user('administrator').admin, isTrue);
    expect(user('head_administrator').admin, isTrue);
    expect(user('owner').admin, isTrue);
    expect(user('global_moderator').admin, isFalse);
    expect(user('member').admin, isFalse);
  });
}
