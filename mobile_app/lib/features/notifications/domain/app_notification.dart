enum NotificationCategory { games, coupons, referral }

class AppNotification {
  final String id;
  final NotificationCategory category;
  final String titleFr;
  final String titleEn;
  final String bodyFr;
  final String bodyEn;
  final String dateLabelFr;
  final String dateLabelEn;
  final String route;

  const AppNotification({
    required this.id,
    required this.category,
    required this.titleFr,
    required this.titleEn,
    required this.bodyFr,
    required this.bodyEn,
    required this.dateLabelFr,
    required this.dateLabelEn,
    required this.route,
  });

  String title(bool en) => en ? titleEn : titleFr;
  String body(bool en) => en ? bodyEn : bodyFr;
  String dateLabel(bool en) => en ? dateLabelEn : dateLabelFr;
}
