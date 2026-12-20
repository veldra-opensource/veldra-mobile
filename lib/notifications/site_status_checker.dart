import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import 'notification_checker.dart';
import 'notification_prefs.dart';

/// Alerte les administrateurs quand le site ne répond plus.
///
/// Le tracker teste le site chaque minute depuis une autre machine et publie
/// le résultat sur `/etat-site`. Le téléphone ne le demande pas au site : s'il
/// est tombé, il ne répondrait pas. Une alerte à la chute, une autre au retour,
/// jamais deux fois la même.
class SiteStatusChecker {
  SiteStatusChecker._();

  static const _id = 7; // fixe : la nouvelle alerte remplace la précédente
  static const _timeout = Duration(seconds: 10);

  /// Lit l'état publié par le tracker ; null s'il est injoignable ou incertain.
  @visibleForTesting
  static Future<String?> fetchStatus({http.Client? client}) async {
    final c = client ?? http.Client();
    try {
      final r = await c.get(Uri.parse('${AppConfig.trackerUrl}/etat-site')).timeout(_timeout);
      if (r.statusCode != 200) return null;
      final status = (jsonDecode(r.body) as Map)['status']?.toString();
      return status == 'online' || status == 'offline' ? status : null;
    } catch (_) {
      return null;
    } finally {
      if (client == null) c.close();
    }
  }

  static Future<void> check({http.Client? client}) async {
    if (kIsWeb) return;
    try {
      final prefs = await NotificationPrefs.load();
      if (!prefs.siteAdmin) return;
      // Tracker injoignable ou cron arrêté : on ne conclut rien.
      final status = await fetchStatus(client: client);
      if (status == null) return;

      final down = status == 'offline';
      if (down == prefs.siteDown) return;
      await prefs.setSiteDown(down);
      if (!prefs.enabled || !prefs.isOn('staff_site')) return;

      await NotificationChecker.notify(
        _id,
        down ? 'Attention, le site n’est plus en ligne' : 'Le site est de nouveau en ligne',
        down ? 'Le tracker ne parvient plus à joindre ${Uri.parse(AppConfig.siteUrl).host}.' : 'Le tracker joint à nouveau le site.',
        'staff_site',
      );
    } catch (_) {
      // Sans incidence : le passage suivant réessaiera.
    }
  }
}
