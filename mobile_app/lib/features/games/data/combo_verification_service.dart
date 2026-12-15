import 'package:dio/dio.dart';

/// Verdict de verification d'un combine soumis au concours.
class ComboVerdict {
  final bool eligible;
  final List<String> reasonCodes;
  final List<String> messages;
  final int matches;
  final double odds;

  const ComboVerdict({required this.eligible, this.reasonCodes = const [], this.messages = const [], this.matches = 0, this.odds = 0});

  factory ComboVerdict.fromJson(Map<String, dynamic> j) => ComboVerdict(
        eligible: j['eligible'] ?? false,
        reasonCodes: ((j['reasonCodes'] as List?) ?? []).map((e) => e.toString()).toList(),
        messages: ((j['messages'] as List?) ?? []).map((e) => e.toString()).toList(),
        matches: (j['matches'] as num?)?.toInt() ?? 0,
        odds: (j['odds'] as num?)?.toDouble() ?? 0,
      );
}

class _BookmakerCoupon {
  final String playerId;
  final int matches;
  final double odds;
  final bool placedToday;
  const _BookmakerCoupon(this.playerId, this.matches, this.odds, this.placedToday);
}

/// Verification effective des combines admissibles au concours.
///
/// Source de verite : le backend (POST /api/v1/games/combos/verify).
/// En attendant le backend reel, un moteur local fait les memes controles
/// contre une base d'exemple des coupons joues chez le bookmaker :
///  1. code au format valide et coupon existant pour cet ID joueur
///  2. coupon joue aujourd'hui
///  3. nombre de matchs >= 3
///  4. cote totale >= 2,00
///  5. depot effectue aujourd'hui sur l'ID (condition de participation)
///  6. un seul coupon par candidat
///  7. coherence entre les valeurs declarees par le client et le coupon reel
class ComboVerificationService {
  final Dio? _dio;
  ComboVerificationService([this._dio]);

  static final _submitted = <String>{};

  static const _db = <String, _BookmakerCoupon>{
    'VB7K2Q9X': _BookmakerCoupon('1029384756', 4, 3.45, true),
    'GA1N228': _BookmakerCoupon('7770011223', 5, 5.20, true),
    'MOTO300': _BookmakerCoupon('2289900112', 3, 2.10, true),
    'LUCKY777': _BookmakerCoupon('5551022033', 3, 2.00, true),
    'GOAL215': _BookmakerCoupon('6060607070', 4, 2.90, true),
    'OLD2024': _BookmakerCoupon('1029384756', 6, 4.00, false),
    'SHORT1': _BookmakerCoupon('1029384756', 2, 1.80, true),
  };

  static const _depositsToday = {'1029384756', '7770011223', '2289900112', '5551022033'};

  Future<ComboVerdict> verify({required String playerId, required String code, int? declaredMatches, double? declaredOdds}) async {
    if (_dio != null) {
      try {
        final res = await _dio.post('/api/v1/games/combos/verify', data: {'playerId': playerId, 'code': code});
        final verdict = ComboVerdict.fromJson(res.data as Map<String, dynamic>);
        if (verdict.eligible) _submitted.add('$playerId|$code');
        return verdict;
      } catch (_) {
        // Repli sur le moteur local tant que le backend n'est pas branche.
      }
    }
    return _verifyLocal(playerId: playerId, code: code, declaredMatches: declaredMatches, declaredOdds: declaredOdds);
  }

  Future<ComboVerdict> _verifyLocal({required String playerId, required String code, int? declaredMatches, double? declaredOdds}) async {
    await Future.delayed(const Duration(milliseconds: 800));
    ComboVerdict reject(List<String> codes, List<String> messages, {int matches = 0, double odds = 0}) =>
        ComboVerdict(eligible: false, reasonCodes: codes, messages: messages, matches: matches, odds: odds);

    if (playerId.trim().isEmpty) {
      return reject(['no_id'], ['Entre ton ID joueur pour participer.']);
    }
    if (code.length < 6 || !RegExp(r'^[A-Z0-9]+$').hasMatch(code)) {
      return reject(['format'], ['Le code du combiné est invalide (6 caractères minimum, lettres et chiffres).']);
    }
    final coupon = _db[code];
    if (coupon == null) {
      return reject(['not_found'], ['Aucun coupon trouvé avec ce code pour cet ID joueur. Vérifie ton code et ton ID.']);
    }
    if (coupon.playerId != playerId) {
      return reject(['wrong_player'], ['Ce coupon appartient à un autre ID joueur.'], matches: coupon.matches, odds: coupon.odds);
    }

    final codes = <String>[];
    final messages = <String>[];

    if (!coupon.placedToday) {
      codes.add('not_today');
      messages.add('Ce coupon a été joué avant aujourd\'hui : seuls les coupons du jour sont admissibles.');
    }
    if (coupon.matches < 3) {
      codes.add('min_matches');
      messages.add('Ce coupon ne contient que ${coupon.matches} match(s) : minimum 3 matchs requis.');
    }
    if (coupon.odds < 2) {
      codes.add('min_odds');
      messages.add('La cote totale du coupon est de ${coupon.odds.toStringAsFixed(2).replaceAll('.', ',')} : minimum 2,00 requis.');
    }
    if (!_depositsToday.contains(playerId)) {
      codes.add('no_deposit');
      messages.add('Aucun dépôt effectué aujourd\'hui sur cet ID : un dépôt minimum de 500 FCFA est requis pour participer.');
    }
    if (_submitted.contains('$playerId|$code')) {
      codes.add('already_submitted');
      messages.add('Tu as déjà soumis un coupon pour ce concours : un seul coupon par candidat.');
    }
    if (declaredMatches != null && declaredMatches != coupon.matches) {
      codes.add('mismatch_matches');
      messages.add('Le nombre de matchs déclaré (${declaredMatches}) ne correspond pas au coupon réel (${coupon.matches} matchs).');
    }
    if (declaredOdds != null && (declaredOdds - coupon.odds).abs() > 0.01) {
      codes.add('mismatch_odds');
      messages.add('La cote déclarée (${declaredOdds.toStringAsFixed(2).replaceAll('.', ',')}) ne correspond pas à la cote réelle du coupon (${coupon.odds.toStringAsFixed(2).replaceAll('.', ',')}).');
    }

    if (codes.isNotEmpty) {
      return reject(codes, messages, matches: coupon.matches, odds: coupon.odds);
    }
    _submitted.add('$playerId|$code');
    return ComboVerdict(eligible: true, matches: coupon.matches, odds: coupon.odds);
  }
}
