class AmbassadorTier {
  final int level;
  final String nameFr;
  final String nameEn;
  final int minGodchildren;

  const AmbassadorTier({required this.level, required this.nameFr, required this.nameEn, required this.minGodchildren});

  String name(bool en) => en ? nameEn : nameFr;
}

/// Mêmes paliers que l'écran Parrainer.
const ambassadorTiers = [
  AmbassadorTier(level: 1, nameFr: 'Ambassadeur', nameEn: 'Ambassador', minGodchildren: 1),
  AmbassadorTier(level: 2, nameFr: 'Bronze', nameEn: 'Bronze', minGodchildren: 5),
  AmbassadorTier(level: 3, nameFr: 'Argent', nameEn: 'Silver', minGodchildren: 15),
  AmbassadorTier(level: 4, nameFr: 'Or', nameEn: 'Gold', minGodchildren: 30),
];

int ambassadorTierIndexFor(int godchildren) {
  var idx = 0;
  for (var i = 0; i < ambassadorTiers.length; i++) {
    if (godchildren >= ambassadorTiers[i].minGodchildren) idx = i;
  }
  return idx;
}

/// Profil du client connecté avec son ID 1xBet et son numéro WhatsApp.
class UserProfile {
  final String playerId;
  final String whatsappNumber;
  final int promoWalletBalanceFcfa;
  final int godchildrenCount;
  final int pointsAvailable;

  const UserProfile({
    required this.playerId,
    required this.whatsappNumber,
    required this.promoWalletBalanceFcfa,
    required this.godchildrenCount,
    required this.pointsAvailable,
  });

  int get tierIndex => ambassadorTierIndexFor(godchildrenCount);
  AmbassadorTier get currentTier => ambassadorTiers[tierIndex];
  AmbassadorTier? get nextTier => tierIndex < ambassadorTiers.length - 1 ? ambassadorTiers[tierIndex + 1] : null;
  int get godchildrenToNext => nextTier == null ? 0 : nextTier!.minGodchildren - godchildrenCount;

  factory UserProfile.fromJson(Map<String, dynamic> j, {required String fallbackPlayerId, required String fallbackWhatsapp}) {
    int asInt(dynamic v, int fallback) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;
    return UserProfile(
      playerId: (j['playerId'] ?? fallbackPlayerId).toString(),
      whatsappNumber: (j['whatsapp'] ?? fallbackWhatsapp).toString(),
      promoWalletBalanceFcfa: asInt(j['promoWalletBalance'], 0),
      godchildrenCount: asInt(j['godchildren'], 0),
      pointsAvailable: asInt(j['pointsAvailable'], 0),
    );
  }
}
