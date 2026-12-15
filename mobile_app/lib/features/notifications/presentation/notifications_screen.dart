import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_localizations.dart';
import '../domain/app_notification.dart';
import 'notifications_provider.dart';

const _navy = Color(0xFF0E2A3F);
const _green = Color(0xFF0ABF7C);

class _CategoryStyle {
  final IconData icon;
  final Color bg;
  final Color fg;
  final String fr;
  final String en;
  const _CategoryStyle(this.icon, this.bg, this.fg, this.fr, this.en);
}

const _styles = {
  NotificationCategory.games: _CategoryStyle(Icons.sports_soccer, Color(0xFFFCE8A6), _navy, 'Jeux & concours', 'Games & contests'),
  NotificationCategory.coupons: _CategoryStyle(Icons.confirmation_number_outlined, Color(0xFFBFF0D2), Color(0xFF0E7A4F), 'Coupons', 'Coupons'),
  NotificationCategory.referral: _CategoryStyle(Icons.card_giftcard, Color(0xFFDDD6FF), Color(0xFF5B4BC4), 'Parrainer', 'Refer'),
};

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = AppLocalizations.of(context)!;
    final en = Localizations.localeOf(context).languageCode == 'en';
    final state = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      appBar: AppBar(
        title: Text(tr.t('notifications', 'Notifications', 'Notifications')),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
              child: Text(tr.t('markAllRead', 'Tout marquer comme lu', 'Mark all as read'), style: const TextStyle(color: _green, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.items.isEmpty
              ? Center(child: Text(tr.t('noNews', 'Aucune nouveauté pour le moment.', 'No news for now.'), style: const TextStyle(color: Colors.grey)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    for (final category in NotificationCategory.values)
                      if (state.items.any((n) => n.category == category)) ...[
                        _sectionHeader(category, en),
                        const SizedBox(height: 10),
                        for (final n in state.items.where((n) => n.category == category))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _card(context, ref, n, en, tr),
                          ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
    );
  }

  Widget _sectionHeader(NotificationCategory category, bool en) {
    final s = _styles[category]!;
    return Row(children: [
      Container(width: 30, height: 30, decoration: BoxDecoration(color: s.bg, shape: BoxShape.circle), child: Icon(s.icon, color: s.fg, size: 17)),
      const SizedBox(width: 8),
      Text(en ? s.en : s.fr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy)),
    ]);
  }

  Widget _card(BuildContext context, WidgetRef ref, AppNotification n, bool en, AppLocalizations tr) {
    final s = _styles[n.category]!;
    final unread = !ref.read(notificationsProvider).readIds.contains(n.id);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        ref.read(notificationsProvider.notifier).markRead(n.id);
        context.push(n.route);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: unread ? _green : Colors.grey.shade200, width: unread ? 1.5 : 1),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: s.bg, borderRadius: BorderRadius.circular(14)), child: Icon(s.icon, color: s.fg, size: 23)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(n.title(en), style: TextStyle(fontSize: 14, fontWeight: unread ? FontWeight.bold : FontWeight.w600, color: _navy))),
              if (unread)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: _green, borderRadius: BorderRadius.circular(999)),
                  child: Text(tr.t('newBadge', 'Nouveau', 'New'), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
            ]),
            const SizedBox(height: 4),
            Text(n.body(en), style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.35)),
            const SizedBox(height: 6),
            Text(n.dateLabel(en), style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ])),
        ]),
      ),
    );
  }
}
