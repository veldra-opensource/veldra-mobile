import 'package:shared_preferences/shared_preferences.dart';

/// Réglages des alertes, gardés sur le téléphone seulement.
class NotificationPrefs {
  NotificationPrefs(this._p);

  /// Relit le disque à chaque fois : la vérification en arrière-plan tourne
  /// dans un autre isolate, et sans relecture l'application garderait en
  /// mémoire des repères périmés, puis réafficherait des alertes déjà vues.
  static Future<NotificationPrefs> load() async {
    final prefs = NotificationPrefs(await SharedPreferences.getInstance());
    await prefs.reload();
    return prefs;
  }

  Future<void> reload() => _p.reload();

  final SharedPreferences _p;

  /// Catégories d'alertes, avec leur libellé et leur valeur par défaut.
  static const categories = <String, (String, String, bool)>{
    'messages': ('Messages privés', 'Nouveau message dans une conversation.', true),
    'mentions': ('Mentions', 'Quelqu’un vous cite dans le chat ou le forum.', true),
    'followed': ('Sujets suivis', 'Réponses dans les sujets que vous suivez, réponse acceptée.', true),
    'forum_all': ('Tout le forum', 'Chaque nouvelle question et chaque réponse du forum. Exclusif à l’application.', false),
    'torrents': ('Mes torrents', 'Publication validée ou refusée, commentaire, Hit & Run, essaim éteint.', true),
    'account': ('Mon compte', 'Points bonus, dons reçus, invitations, rappels du staff.', true),
    'staff_torrents': ('Torrents à valider', 'Pour l’équipe : la file de validation grandit.', true),
    'staff_reports': ('Signalements', 'Pour l’équipe : un nouveau signalement est ouvert.', true),
    'staff_site': ('Site hors ligne', 'Pour les administrateurs : le tracker ne joint plus le site.', true),
  };

  /// Type de notification du site → catégorie de l'application.
  static String categoryOf(String type) {
    if (type == 'forum.mention' || type == 'chat.mention') return 'mentions';
    if (type.startsWith('forum.')) return 'followed';
    if (type.startsWith('torrent.')) return type == 'torrent.submitted' ? 'staff_torrents' : 'torrents';
    if (type == 'report.submitted' || type == 'support.submitted') return 'staff_reports';
    return 'account';
  }

  bool get enabled => _p.getBool('notif.enabled') ?? true;
  Future<void> setEnabled(bool v) => _p.setBool('notif.enabled', v);

  bool isOn(String category) => _p.getBool('notif.$category') ?? (categories[category]?.$3 ?? true);
  Future<void> set(String category, bool v) => _p.setBool('notif.$category', v);

  /// Intervalle entre deux vérifications en arrière-plan (15 minutes au minimum, imposé par Android).
  int get minutes => _p.getInt('notif.minutes') ?? 15;
  Future<void> setMinutes(int v) => _p.setInt('notif.minutes', v);

  // Repères du dernier passage.
  String? get since => _p.getString('notif.since');
  Future<void> setSince(String v) => _p.setString('notif.since', v);
  int get forumAfter => _p.getInt('notif.forum_after') ?? 0;
  Future<void> setForumAfter(int v) => _p.setInt('notif.forum_after', v);
  String get conversationsSeen => _p.getString('notif.conversations') ?? '';
  Future<void> setConversationsSeen(String v) => _p.setString('notif.conversations', v);
  int get pendingTorrents => _p.getInt('notif.pending_torrents') ?? 0;
  Future<void> setPendingTorrents(int v) => _p.setInt('notif.pending_torrents', v);
  int get openReports => _p.getInt('notif.open_reports') ?? 0;
  Future<void> setOpenReports(int v) => _p.setInt('notif.open_reports', v);

  /// Compte administrateur : retenu sur le téléphone, car quand le site est
  /// tombé on ne peut plus lui demander le rôle du compte.
  bool get siteAdmin => _p.getBool('notif.site_admin') ?? false;
  Future<void> setSiteAdmin(bool v) => _p.setBool('notif.site_admin', v);

  /// Le site était-il déclaré hors ligne au dernier passage ?
  bool get siteDown => _p.getBool('notif.site_down') ?? false;
  Future<void> setSiteDown(bool v) => _p.setBool('notif.site_down', v);

  /// Clés des alertes déjà affichées, pour ne jamais montrer deux fois la
  /// même, même si deux vérifications se croisent.
  static const _shownLimit = 200;
  List<String> get shown => _p.getStringList('notif.shown') ?? const [];

  /// Ajoute les clés en gardant les plus récentes seulement.
  Future<void> addShown(Iterable<String> keys) async {
    final all = [...shown, ...keys];
    await _p.setStringList('notif.shown', all.length > _shownLimit ? all.sublist(all.length - _shownLimit) : all);
  }

  /// Oublie les repères (changement de compte, déconnexion).
  Future<void> resetMarks() async {
    for (final k in [
      'notif.since',
      'notif.forum_after',
      'notif.conversations',
      'notif.pending_torrents',
      'notif.open_reports',
      'notif.shown',
      'notif.site_admin',
      'notif.site_down',
    ]) {
      await _p.remove(k);
    }
  }
}
