import 'package:dio/dio.dart';
import '../domain/coupon_model.dart';

class CouponService {
  final Dio _dio;
  CouponService(this._dio);

  /// GET /api/v1/coupons?date=YYYY-MM-DD
  /// Renvoie les coupons du jour (status 'today') et les résultats
  /// publiés en fin de journée (status 'won' / 'lost').
  Future<List<Coupon>> list({String? q}) async {
    try {
      final res = await _dio.get('/api/v1/coupons', queryParameters: {'q': q});
      return (res.data as List).map((e) => Coupon.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return _mock();
    }
  }

  static List<Coupon> _mock() {
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59);
    final yesterday = endOfDay.subtract(const Duration(days: 1));
    return [
      Coupon(id: 't1', code: 'GAIN228', title: 'Combiné du jour', description: 'Victoire d\'Arsenal et plus de 2,5 buts dans le match.', matchLabel: 'Tottenham vs Arsenal · 20:45', odds: 2.45, imageSeed: 0, status: 'today', validUntil: endOfDay),
      Coupon(id: 't2', code: 'MOTO300', title: 'Spécial Bonus', description: 'Jusqu\'à 300% de bonus sur votre premier dépôt, moto en jeu.', matchLabel: 'Real Madrid vs Barcelone · 21:00', odds: 3.10, imageSeed: 1, status: 'today', validUntil: endOfDay),
      Coupon(id: 't3', code: 'JACKPOT10', title: 'Jackpot du soir', description: 'Le combiné des parieurs aguerris : 4 matchs, grosse cote.', matchLabel: 'PSG vs Marseille · 20:45', odds: 5.80, imageSeed: 2, status: 'today', validUntil: endOfDay),
      Coupon(id: 'r1', code: 'HIER100', title: 'Combiné du jour', description: 'Victoire de l\'Inter et plus de 1,5 but.', matchLabel: 'Inter vs Juventus · 20:45', odds: 1.90, imageSeed: 3, status: 'won', gain: 4500, validUntil: yesterday),
      Coupon(id: 'r2', code: 'SOIR777', title: 'Jackpot du soir', description: 'Liverpool et Chelsea marquent tous les deux.', matchLabel: 'Liverpool vs Chelsea · 21:00', odds: 2.10, imageSeed: 4, status: 'lost', gain: 1000, validUntil: yesterday),
    ];
  }
}
