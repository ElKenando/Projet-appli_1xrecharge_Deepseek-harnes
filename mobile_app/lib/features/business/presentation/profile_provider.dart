import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/language_provider.dart';
import '../data/profile_service.dart';
import '../domain/profile_model.dart';

class ProfileState {
  final UserProfile? profile;
  final bool loading;
  final String? error;

  const ProfileState({this.profile, this.loading = false, this.error});
}

class ProfileController extends Notifier<ProfileState> {
  static const _kPlayerId = 'profile_player_id';
  static const _kWhatsapp = 'profile_whatsapp';
  static const _kPromoBalance = 'profile_promo_balance';
  static const _kGodchildren = 'profile_godchildren';
  static const _kPoints = 'profile_points';

  @override
  ProfileState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final playerId = prefs.getString(_kPlayerId);
    final whatsapp = prefs.getString(_kWhatsapp);
    if (playerId == null || whatsapp == null) return const ProfileState();
    return ProfileState(
      profile: UserProfile(
        playerId: playerId,
        whatsappNumber: whatsapp,
        promoWalletBalanceFcfa: prefs.getInt(_kPromoBalance) ?? 0,
        godchildrenCount: prefs.getInt(_kGodchildren) ?? 0,
        pointsAvailable: prefs.getInt(_kPoints) ?? 0,
      ),
    );
  }

  Future<bool> login(String playerId, String whatsappNumber) async {
    state = const ProfileState(loading: true);
    try {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.mobcash.example', connectTimeout: const Duration(seconds: 5)));
      final profile = await ProfileService(dio).login(playerId: playerId, whatsappNumber: whatsappNumber);
      state = ProfileState(profile: profile);
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_kPlayerId, profile.playerId);
      await prefs.setString(_kWhatsapp, profile.whatsappNumber);
      await prefs.setInt(_kPromoBalance, profile.promoWalletBalanceFcfa);
      await prefs.setInt(_kGodchildren, profile.godchildrenCount);
      await prefs.setInt(_kPoints, profile.pointsAvailable);
      return true;
    } catch (_) {
      state = const ProfileState(error: 'login_failed');
      return false;
    }
  }

  Future<void> logout() async {
    state = const ProfileState();
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_kPlayerId);
    await prefs.remove(_kWhatsapp);
    await prefs.remove(_kPromoBalance);
    await prefs.remove(_kGodchildren);
    await prefs.remove(_kPoints);
  }
}

final profileProvider = NotifierProvider<ProfileController, ProfileState>(ProfileController.new);
