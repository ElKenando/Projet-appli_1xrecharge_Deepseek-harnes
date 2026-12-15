class BusinessInfo {
  final String agentId;
  final String status;
  final int balance;
  final int dailyVolume;
  final int monthlyVolume;
  final String supportPhone;
  final String supportEmail;

  BusinessInfo({
    required this.agentId,
    required this.status,
    required this.balance,
    required this.dailyVolume,
    required this.monthlyVolume,
    required this.supportPhone,
    required this.supportEmail,
  });

  factory BusinessInfo.fromJson(Map<String, dynamic> j) => BusinessInfo(
        agentId: j['agentId'],
        status: j['status'],
        balance: j['balance'] ?? 0,
        dailyVolume: j['dailyVolume'] ?? 0,
        monthlyVolume: j['monthlyVolume'] ?? 0,
        supportPhone: j['supportPhone'] ?? '',
        supportEmail: j['supportEmail'] ?? '',
      );
}