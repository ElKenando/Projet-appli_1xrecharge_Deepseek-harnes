import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/language_provider.dart';
import '../data/notification_service.dart';
import '../domain/app_notification.dart';

class NotificationsState {
  final List<AppNotification> items;
  final Set<String> readIds;
  final bool loading;

  const NotificationsState({this.items = const [], this.readIds = const {}, this.loading = true});

  int get unreadCount => items.where((n) => !readIds.contains(n.id)).length;

  NotificationsState copyWith({List<AppNotification>? items, Set<String>? readIds, bool? loading}) {
    return NotificationsState(
      items: items ?? this.items,
      readIds: readIds ?? this.readIds,
      loading: loading ?? this.loading,
    );
  }
}

class NotificationsController extends Notifier<NotificationsState> {
  static const _readKey = 'notifications_read_ids';

  @override
  NotificationsState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final read = (prefs.getStringList(_readKey) ?? const []).toSet();
    Future.microtask(_load);
    return NotificationsState(readIds: read);
  }

  Future<void> _load() async {
    final items = await NotificationService().list();
    // Provider non-autoDispose : toujours vivant tant que l'app tourne.
    state = state.copyWith(items: items, loading: false);
  }

  Future<void> _persist() async {
    await ref.read(sharedPreferencesProvider).setStringList(_readKey, state.readIds.toList());
  }

  void markRead(String id) {
    if (state.readIds.contains(id)) return;
    state = state.copyWith(readIds: {...state.readIds, id});
    _persist();
  }

  void markAllRead() {
    state = state.copyWith(readIds: {...state.readIds, for (final n in state.items) n.id});
    _persist();
  }
}

final notificationsProvider = NotifierProvider<NotificationsController, NotificationsState>(NotificationsController.new);

/// Nombre de nouveautés non lues des sections Jeux, Coupons et Parrainer :
/// alimente le badge de la cloche sur l'accueil.
final unreadNotificationsProvider = Provider<int>((ref) => ref.watch(notificationsProvider).unreadCount);
