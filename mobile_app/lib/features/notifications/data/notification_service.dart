import 'package:dio/dio.dart';
import '../../coupons/data/coupon_service.dart';
import '../../coupons/domain/coupon_model.dart';
import '../domain/app_notification.dart';

String _fmt(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  final en = v < 0 ? '-' : '';
  buf.write(en);
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// Construit les nouveautés affichées par la cloche de l'accueil à partir
/// des contenus des sections Jeux & concours, Coupons et Parrainer.
/// (En attendant le backend : mêmes sources que les écrans concernés.)
class NotificationService {
  Future<List<AppNotification>> list() async {
    final items = <AppNotification>[..._gamesNews(), ..._referralNews()];

    final dio = Dio(BaseOptions(baseUrl: 'https://api.mobcash.example'));
    final coupons = await CouponService(dio).list();
    final couponItems = coupons.map(_couponNews).toList()
      ..sort((a, b) => _order(a.id).compareTo(_order(b.id)));
    items.insertAll(2, couponItems);
    return items;
  }

  // Coupons du jour d'abord, puis les résultats.
  int _order(String id) => id.startsWith('coupon-result') ? 1 : 0;

  AppNotification _couponNews(Coupon c) {
    final match = c.matchLabel != null ? ' · ${c.matchLabel}' : '';
    if (c.isResult) {
      final won = c.isWon;
      final gain = c.gain != null ? ' — ${_fmt(c.gain!)} FCFA' : '';
      return AppNotification(
        id: 'coupon-result-${c.id}',
        category: NotificationCategory.coupons,
        titleFr: won ? 'Coupon gagnant : ${c.code}' : 'Résultat du coupon : ${c.code}',
        titleEn: won ? 'Winning coupon: ${c.code}' : 'Coupon result: ${c.code}',
        bodyFr: won
            ? '${c.title}$match$gain. Bravo, ton coupon est gagnant !'
            : '${c.title}$match n\'a pas rapporté cette fois. De nouveaux coupons arrivent chaque jour.',
        bodyEn: won
            ? '${c.title}$match$gain. Congrats, your coupon won!'
            : '${c.title}$match did not pay off this time. New coupons drop every day.',
        dateLabelFr: 'Hier',
        dateLabelEn: 'Yesterday',
        route: '/coupons',
      );
    }
    final odds = c.odds != null ? ' — cote ${c.odds!.toStringAsFixed(2).replaceAll('.', ',')}' : '';
    return AppNotification(
      id: 'coupon-${c.id}',
      category: NotificationCategory.coupons,
      titleFr: 'Nouveau coupon : ${c.title}',
      titleEn: 'New coupon: ${c.title}',
      bodyFr: '${c.description}$match$odds. Code : ${c.code}.',
      bodyEn: '${c.description}$match — odds ${c.odds?.toStringAsFixed(2) ?? ''}. Code: ${c.code}.',
      dateLabelFr: 'Aujourd\'hui',
      dateLabelEn: 'Today',
      route: '/coupons',
    );
  }

  List<AppNotification> _gamesNews() => const [
        AppNotification(
          id: 'games-prono-du-jour',
          category: NotificationCategory.games,
          titleFr: 'Pronostic du jour',
          titleEn: 'Bet of the day',
          bodyFr: 'Arsenal vs Chelsea · Coup d\'envoi à 20:45 — à gagner : 10 000 FCFA + 1 moto. Donne ton score avant la clôture !',
          bodyEn: 'Arsenal vs Chelsea · Kickoff 20:45 — up for grabs: 10,000 FCFA + 1 motorbike. Predict the score before closing!',
          dateLabelFr: 'Aujourd\'hui',
          dateLabelEn: 'Today',
          route: '/games',
        ),
        AppNotification(
          id: 'games-combo',
          category: NotificationCategory.games,
          titleFr: 'Combinés gagnants ouverts',
          titleEn: 'Winning combos are open',
          bodyFr: 'Dépose ton combiné du soir : 25 000 FCFA par gagnant. Les participants déjà en lice s\'affichent en direct.',
          bodyEn: 'Submit your evening combo: 25,000 FCFA per winner. Entrants already in the race show live.',
          dateLabelFr: 'Aujourd\'hui',
          dateLabelEn: 'Today',
          route: '/games',
        ),
      ];

  List<AppNotification> _referralNews() => const [
        AppNotification(
          id: 'referral-gain-kossi',
          category: NotificationCategory.referral,
          titleFr: 'Nouveau gain de parrainage',
          titleEn: 'New referral earning',
          bodyFr: '1er dépôt de Kossi A. : +1 000 FCFA et +200 pts sur ton programme Parrainer.',
          bodyEn: 'Kossi A.\'s 1st deposit: +1,000 FCFA and +200 pts on your Refer program.',
          dateLabelFr: '8 déc. - 19:24',
          dateLabelEn: 'Dec 8 - 19:24',
          route: '/referral',
        ),
        AppNotification(
          id: 'referral-gain-awa',
          category: NotificationCategory.referral,
          titleFr: 'Nouveau gain de parrainage',
          titleEn: 'New referral earning',
          bodyFr: 'Dépôts de Awa D. : +250 FCFA et +50 pts sur ton programme Parrainer.',
          bodyEn: 'Awa D.\'s deposits: +250 FCFA and +50 pts on your Refer program.',
          dateLabelFr: '6 déc. - 12:03',
          dateLabelEn: 'Dec 6 - 12:03',
          route: '/referral',
        ),
      ];
}
