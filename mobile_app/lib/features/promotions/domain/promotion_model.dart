class Promotion {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? deepLink;
  final DateTime validUntil;
  final bool active;
  final String badge;

  Promotion({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    this.deepLink,
    required this.validUntil,
    required this.active,
    required this.badge,
  });

  factory Promotion.fromJson(Map<String, dynamic> j) => Promotion(
        id: j['id'],
        title: j['title'],
        description: j['description'],
        imageUrl: j['imageUrl'],
        deepLink: j['deepLink'],
        validUntil: DateTime.parse(j['validUntil']),
        active: j['active'] ?? true,
        badge: j['badge'] ?? '',
      );
}