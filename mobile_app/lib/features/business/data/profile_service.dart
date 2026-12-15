import 'package:dio/dio.dart';
import '../domain/profile_model.dart';

/// Connexion du client avec uniquement son ID 1xBet et son numéro WhatsApp.
/// En attendant le backend (même patron que CouponService) : tentative d'API,
/// puis repli sur le profil de démonstration — mêmes chiffres que l'écran
/// Parrainer (portefeuille 12 500 FCFA, 12 filleuls, 2 500 points).
class ProfileService {
  final Dio _dio;
  ProfileService(this._dio);

  Future<UserProfile> login({required String playerId, required String whatsappNumber}) async {
    try {
      final res = await _dio.post('/api/v1/auth/login', data: {'playerId': playerId, 'whatsapp': whatsappNumber});
      if (res.data is Map) {
        return UserProfile.fromJson(
          Map<String, dynamic>.from(res.data as Map),
          fallbackPlayerId: playerId,
          fallbackWhatsapp: whatsappNumber,
        );
      }
    } catch (_) {
      // Backend pas encore disponible : profil de démonstration ci-dessous.
    }
    return UserProfile(
      playerId: playerId,
      whatsappNumber: whatsappNumber,
      promoWalletBalanceFcfa: 12500,
      godchildrenCount: 12,
      pointsAvailable: 2500,
    );
  }
}
