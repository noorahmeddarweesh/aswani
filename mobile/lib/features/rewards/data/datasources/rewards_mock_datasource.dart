import 'dart:math';

import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/rewards.dart';
import 'rewards_datasource.dart';

class RewardsMockDataSource implements RewardsDataSource {
  RewardsMockDataSource({
    this.delay = const Duration(milliseconds: 250),
    this.initialCoins = 600,
    this.simulationEnabled = true,
  }) : _coins = initialCoins;

  final Duration delay;
  final int initialCoins;
  final bool simulationEnabled;
  int _coins;
  int _redemptionCounter = 0;
  final Map<String, Map<String, dynamic>> _idempotencyResults = {};
  final List<Map<String, dynamic>> _redemptions = [];

  static const _providerEn = 'Sample provider';
  static const _providerAr = 'مزود تجريبي';
  static const _descriptionEn =
      'Illustrative offer only. No business partnership or real discount.';
  static const _descriptionAr =
      'عرض توضيحي فقط. لا توجد شراكة تجارية أو خصم حقيقي.';
  static const _termsEn =
      'Available for simulation only. Codes cannot be used at real businesses and do not represent an offer or booking. Coins are deducted once on confirmation.';
  static const _termsAr =
      'متاح للمحاكاة فقط. لا يمكن استخدام الأكواد لدى شركات حقيقية ولا تمثل عرضًا أو حجزًا. تُخصم العملات مرة واحدة عند التأكيد.';

  List<Map<String, dynamic>> get _rewards => [
    _reward(
      'r_frame',
      RewardCategory.experiences,
      'Nile Explorer profile frame',
      'إطار ملف مستكشف النيل',
      AppImages.homeHero,
      180,
    ),
    _reward(
      'r_cafe',
      RewardCategory.food,
      'Local café coupon · sample',
      'قسيمة مقهى محلي · تجريبية',
      AppImages.nubianVillage,
      350,
    ),
    _reward(
      'r_stay',
      RewardCategory.stays,
      'Nile stay preview',
      'معاينة إقامة على النيل',
      AppImages.philaeTemple,
      500,
    ),
    _reward(
      'r_market',
      RewardCategory.localBusinesses,
      'Aswan local shop sample',
      'متجر أسواني تجريبي',
      AppImages.elephantineIsland,
      220,
    ),
  ];

  Map<String, dynamic> _reward(
    String id,
    RewardCategory category,
    String titleEn,
    String titleAr,
    String image,
    int cost,
  ) => {
    'id': id,
    'category': category.wire,
    'title_en': titleEn,
    'title_ar': titleAr,
    'image': image,
    'cost_coins': cost,
    'is_demo': true,
    'provider_en': _providerEn,
    'provider_ar': _providerAr,
    'description_en': _descriptionEn,
    'description_ar': _descriptionAr,
    'terms_en': _termsEn,
    'terms_ar': _termsAr,
    'is_available': true,
  };

  Future<void> _wait() => Future<void>.delayed(delay);

  Map<String, dynamic> _page(
    List<Map<String, dynamic>> items,
    int page,
    int limit,
  ) {
    final start = (page - 1) * limit;
    final data = start >= items.length
        ? <Map<String, dynamic>>[]
        : items.skip(start).take(limit).toList();
    return {
      'data': data,
      'meta': {
        'page': page,
        'limit': limit,
        'total': items.length,
        'total_pages': items.isEmpty ? 1 : (items.length / limit).ceil(),
      },
    };
  }

  void _validatePage(int page, int limit) {
    if (page < 1 || limit < 1 || limit > 50) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Invalid page or page size.',
        statusCode: 422,
        details: {'page': 'INVALID'},
      );
    }
  }

  @override
  Future<Map<String, dynamic>> getSummary() async {
    await _wait();
    return {
      'data': {
        'coins': _coins,
        'redeemed_count': _redemptions.length,
        'is_demo_balance': true,
      },
    };
  }

  @override
  Future<Map<String, dynamic>> getRewards({
    String? category,
    required int page,
    required int limit,
  }) async {
    await _wait();
    _validatePage(page, limit);
    final rewards = _rewards
        .where(
          (reward) =>
              category == null ||
              category.isEmpty ||
              reward['category'] == category,
        )
        .toList();
    return _page(rewards, page, limit);
  }

  @override
  Future<Map<String, dynamic>> getReward(String id) async {
    await _wait();
    final reward = _rewards.where((item) => item['id'] == id).firstOrNull;
    if (reward == null) {
      throw const AppException(
        code: ErrorCodes.rewardNotFound,
        message: 'The reward could not be found.',
        statusCode: 404,
      );
    }
    return {'data': reward};
  }

  @override
  Future<Map<String, dynamic>> redeem(String id, String idempotencyKey) async {
    await _wait();
    final repeated = _idempotencyResults[idempotencyKey];
    if (repeated != null) return repeated;

    final reward = _rewards.where((item) => item['id'] == id).firstOrNull;
    if (reward == null) {
      throw const AppException(
        code: ErrorCodes.rewardNotFound,
        message: 'The reward could not be found.',
        statusCode: 404,
      );
    }
    if (reward['is_available'] != true) {
      throw const AppException(
        code: ErrorCodes.rewardUnavailable,
        message: 'This reward is unavailable.',
        statusCode: 409,
      );
    }
    final cost = reward['cost_coins'] as int;
    if (_coins < cost) {
      throw AppException(
        code: ErrorCodes.insufficientCoins,
        message: 'Insufficient SYENU Coins.',
        statusCode: 409,
        details: {'coins': _coins.toString()},
      );
    }

    _coins -= cost;
    _redemptionCounter++;
    final now = DateTime.now();
    final random = Random();
    final code = 'DEMO-SYENU-${10000 + random.nextInt(90000)}';
    final redemption = {
      'id': 'redemption_$_redemptionCounter',
      'reward_id': id,
      'title_en': reward['title_en'],
      'title_ar': reward['title_ar'],
      'image': reward['image'],
      'code': code,
      'status': RedemptionStatus.active.wire,
      'coins_spent': cost,
      'redeemed_at': now.toIso8601String(),
      'used_at': null,
      'expires_at': now.add(const Duration(days: 30)).toIso8601String(),
    };
    _redemptions.insert(0, redemption);
    final result = {
      'data': {'redemption': redemption, 'balance_after': _coins},
    };
    _idempotencyResults[idempotencyKey] = result;
    return result;
  }

  @override
  Future<Map<String, dynamic>> getRedemptions({
    required String status,
    required int page,
    required int limit,
  }) async {
    await _wait();
    _validatePage(page, limit);
    final normalized = RedemptionStatus.fromWire(status).wire;
    final items = _redemptions
        .where((item) => item['status'] == normalized)
        .toList();
    return _page(items, page, limit);
  }

  @override
  Future<Map<String, dynamic>> useRedemption(String id) async {
    await _wait();
    if (!simulationEnabled) {
      throw const AppException(
        code: ErrorCodes.simulationDisabled,
        message: 'Redemption use simulation is disabled.',
        statusCode: 403,
      );
    }
    final redemption = _redemptions
        .where((item) => item['id'] == id)
        .firstOrNull;
    if (redemption == null ||
        redemption['status'] != RedemptionStatus.active.wire) {
      throw const AppException(
        code: ErrorCodes.redemptionNotActive,
        message: 'This redemption is not active.',
        statusCode: 409,
      );
    }
    redemption
      ..['status'] = RedemptionStatus.used.wire
      ..['used_at'] = DateTime.now().toIso8601String();
    return {'data': redemption};
  }
}
