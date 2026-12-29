import '../../../../core/pagination/paged.dart';
import '../../domain/entities/rewards.dart';

abstract final class RewardsDtos {
  static RewardSummary summary(Map<String, dynamic> json) => RewardSummary(
    coins: json['coins'] as int? ?? 0,
    redeemedCount: json['redeemed_count'] as int? ?? 0,
    isDemoBalance: json['is_demo_balance'] as bool? ?? true,
  );

  static Reward reward(Map<String, dynamic> json) => Reward(
    id: json['id'] as String,
    category:
        RewardCategory.fromWire(json['category'] as String?) ??
        RewardCategory.food,
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    image: json['image'] as String? ?? '',
    costCoins: json['cost_coins'] as int? ?? 0,
    isDemo: json['is_demo'] as bool? ?? true,
  );

  static RewardDetail detail(Map<String, dynamic> json) {
    final base = reward(json);
    return RewardDetail(
      id: base.id,
      category: base.category,
      titleEn: base.titleEn,
      titleAr: base.titleAr,
      image: base.image,
      costCoins: base.costCoins,
      isDemo: base.isDemo,
      providerEn: json['provider_en'] as String? ?? '',
      providerAr: json['provider_ar'] as String? ?? '',
      descriptionEn: json['description_en'] as String? ?? '',
      descriptionAr: json['description_ar'] as String? ?? '',
      termsEn: json['terms_en'] as String? ?? '',
      termsAr: json['terms_ar'] as String? ?? '',
      isAvailable: json['is_available'] as bool? ?? true,
    );
  }

  static Redemption redemption(Map<String, dynamic> json) => Redemption(
    id: json['id'] as String,
    rewardId: json['reward_id'] as String? ?? '',
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    image: json['image'] as String? ?? '',
    code: json['code'] as String? ?? '',
    status: RedemptionStatus.fromWire(json['status'] as String?),
    coinsSpent: json['coins_spent'] as int? ?? 0,
    redeemedAt:
        DateTime.tryParse(json['redeemed_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    usedAt: json['used_at'] is String
        ? DateTime.tryParse(json['used_at'] as String)
        : null,
    expiresAt: json['expires_at'] is String
        ? DateTime.tryParse(json['expires_at'] as String)
        : null,
  );

  static RewardPage<T> page<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) {
    final result = Paged.fromJson(json, item);
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};
    return RewardPage(
      data: result.items,
      page: result.page,
      limit: meta['limit'] as int? ?? 20,
      total: result.total ?? result.items.length,
      totalPages: result.totalPages,
    );
  }

  static RewardRedemptionResult redemptionResult(Map<String, dynamic> json) =>
      RewardRedemptionResult(
        redemption: redemption(json['redemption'] as Map<String, dynamic>),
        balanceAfter: json['balance_after'] as int? ?? 0,
      );
}
