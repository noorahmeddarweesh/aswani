String _pick(String languageCode, String en, String ar) =>
    languageCode == 'ar' && ar.isNotEmpty ? ar : en;

enum RewardCategory {
  food('food'),
  experiences('experiences'),
  stays('stays'),
  localBusinesses('local_businesses');

  const RewardCategory(this.wire);
  final String wire;

  static RewardCategory? fromWire(String? value) =>
      values.where((category) => category.wire == value).firstOrNull;
}

enum RedemptionStatus {
  active('active'),
  used('used'),
  expired('expired');

  const RedemptionStatus(this.wire);
  final String wire;

  static RedemptionStatus fromWire(String? value) => values.firstWhere(
    (status) => status.wire == value,
    orElse: () => RedemptionStatus.active,
  );
}

class RewardSummary {
  const RewardSummary({
    required this.coins,
    required this.redeemedCount,
    required this.isDemoBalance,
  });

  final int coins;
  final int redeemedCount;
  final bool isDemoBalance;
}

class Reward {
  const Reward({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.titleAr,
    required this.image,
    required this.costCoins,
    required this.isDemo,
  });

  final String id;
  final RewardCategory category;
  final String titleEn;
  final String titleAr;
  final String image;
  final int costCoins;
  final bool isDemo;

  String title(String languageCode) => _pick(languageCode, titleEn, titleAr);
}

class RewardDetail extends Reward {
  const RewardDetail({
    required super.id,
    required super.category,
    required super.titleEn,
    required super.titleAr,
    required super.image,
    required super.costCoins,
    required super.isDemo,
    required this.providerEn,
    required this.providerAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.termsEn,
    required this.termsAr,
    required this.isAvailable,
  });

  final String providerEn;
  final String providerAr;
  final String descriptionEn;
  final String descriptionAr;
  final String termsEn;
  final String termsAr;
  final bool isAvailable;

  String provider(String languageCode) =>
      _pick(languageCode, providerEn, providerAr);
  String description(String languageCode) =>
      _pick(languageCode, descriptionEn, descriptionAr);
  String terms(String languageCode) => _pick(languageCode, termsEn, termsAr);
}

class Redemption {
  const Redemption({
    required this.id,
    required this.rewardId,
    required this.titleEn,
    required this.titleAr,
    required this.image,
    required this.code,
    required this.status,
    required this.coinsSpent,
    required this.redeemedAt,
    required this.usedAt,
    required this.expiresAt,
  });

  final String id;
  final String rewardId;
  final String titleEn;
  final String titleAr;
  final String image;
  final String code;
  final RedemptionStatus status;
  final int coinsSpent;
  final DateTime redeemedAt;
  final DateTime? usedAt;
  final DateTime? expiresAt;

  String title(String languageCode) => _pick(languageCode, titleEn, titleAr);
}

class RewardRedemptionResult {
  const RewardRedemptionResult({
    required this.redemption,
    required this.balanceAfter,
  });

  final Redemption redemption;
  final int balanceAfter;
}

class RewardPage<T> {
  const RewardPage({
    required this.data,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<T> data;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
}
