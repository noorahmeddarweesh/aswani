import 'package:aswani/core/errors/app_exception.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/features/rewards/data/datasources/rewards_mock_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RewardsMockDataSource', () {
    test('serves summary, catalog filters, detail and redemptions', () async {
      final source = RewardsMockDataSource(delay: Duration.zero);

      final summary = await source.getSummary();
      expect((summary['data'] as Map<String, dynamic>)['coins'], 600);
      expect((summary['data'] as Map<String, dynamic>)['redeemed_count'], 0);

      final catalog = await source.getRewards(page: 1, limit: 20);
      expect((catalog['data'] as List<dynamic>), hasLength(4));
      final food = await source.getRewards(
        category: 'food',
        page: 1,
        limit: 20,
      );
      expect((food['data'] as List<dynamic>), hasLength(1));

      final detail = await source.getReward('r_cafe');
      final detailData = detail['data'] as Map<String, dynamic>;
      expect(detailData['title_en'], 'Local café coupon · sample');
      expect(detailData['is_available'], isTrue);

      final redemptions = await source.getRedemptions(
        status: 'active',
        page: 1,
        limit: 20,
      );
      expect((redemptions['data'] as List<dynamic>), isEmpty);
    });

    test('redeems once, is idempotent, and marks a redemption used', () async {
      final source = RewardsMockDataSource(delay: Duration.zero);
      const key = 'test-idempotency-key';

      final first = await source.redeem('r_frame', key);
      final repeated = await source.redeem('r_frame', key);
      expect(first, repeated);
      final firstData = first['data'] as Map<String, dynamic>;
      expect(firstData['balance_after'], 420);
      final redemption = firstData['redemption'] as Map<String, dynamic>;
      expect(redemption['code'], startsWith('DEMO-SYENU-'));

      final summary = await source.getSummary();
      expect((summary['data'] as Map<String, dynamic>)['coins'], 420);
      expect((summary['data'] as Map<String, dynamic>)['redeemed_count'], 1);

      final used = await source.useRedemption(redemption['id'] as String);
      expect((used['data'] as Map<String, dynamic>)['status'], 'used');
    });

    test('enforces insufficient coins and unknown rewards', () async {
      final source = RewardsMockDataSource(
        delay: Duration.zero,
        initialCoins: 100,
      );

      await expectLater(
        source.redeem('r_cafe', 'too-low'),
        throwsA(
          isA<AppException>().having(
            (error) => error.code,
            'code',
            ErrorCodes.insufficientCoins,
          ),
        ),
      );
      await expectLater(
        source.getReward('missing'),
        throwsA(
          isA<AppException>().having(
            (error) => error.code,
            'code',
            ErrorCodes.rewardNotFound,
          ),
        ),
      );
    });
  });
}
