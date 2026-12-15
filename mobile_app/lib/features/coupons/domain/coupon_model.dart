class Coupon {
  final String id;
  final String code;
  final String title;
  final String description;
  final String? matchLabel;
  final String? imageUrl;
  final double? odds;
  final int imageSeed;
  final String status; // 'today' | 'pending' | 'won' | 'lost'
  final int? gain;
  final double discount;
  final DateTime validUntil;
  final bool used;

  const Coupon({
    required this.id,
    required this.code,
    this.title = '',
    this.description = '',
    this.matchLabel,
    this.imageUrl,
    this.odds,
    this.imageSeed = 0,
    this.status = 'today',
    this.gain,
    this.discount = 0,
    required this.validUntil,
    this.used = false,
  });

  bool get isWon => status == 'won';
  bool get isLost => status == 'lost';
  bool get isResult => isWon || isLost;

  factory Coupon.fromJson(Map<String, dynamic> j) {
    DateTime valid;
    try {
      valid = DateTime.parse(j['validUntil'] as String);
    } catch (_) {
      valid = DateTime.now().add(const Duration(days: 1));
    }
    return Coupon(
      id: (j['id'] ?? '').toString(),
      code: (j['code'] ?? '').toString(),
      title: (j['title'] ?? j['description'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      matchLabel: j['matchLabel']?.toString(),
      imageUrl: j['imageUrl']?.toString(),
      odds: (j['odds'] as num?)?.toDouble(),
      imageSeed: (j['imageSeed'] as num?)?.toInt() ?? 0,
      status: (j['status'] ?? 'today').toString(),
      gain: (j['gain'] as num?)?.toInt(),
      discount: (j['discount'] ?? 0).toDouble(),
      validUntil: valid,
      used: j['used'] ?? false,
    );
  }
}
