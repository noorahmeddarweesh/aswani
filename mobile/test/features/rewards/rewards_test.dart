import 'dart:async';

import 'package:aswani/core/errors/app_exception.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/features/rewards/data/datasources/rewards_mock_datasource.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/rewards/rewards_providers.dart';
import 'package:aswani/features/rewards/rewards_routes.dart';
import 'package:aswani/shared/widgets/state_views.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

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

  testWidgets('the store shows a skeleton, then an error with Retry, then '
      'the rewards', (tester) async {
    final container = await pumpApp(
      tester,
      overrides: [rewardsDataSourceProvider.overrideWithValue(_FlakyRewards())],
    );
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_test',
            displayName: 'Test Explorer',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider)..go('/home');
    await tester.pumpAndSettle();
    unawaited(router.push(RewardsRoutes.store));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SkeletonBox), findsWidgets);

    await tester.pumpAndSettle();
    expect(
      find.text('No internet connection. Check your network and try again.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Try again'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Local café coupon · sample'), findsOneWidget);
  });

  testWidgets('the store shows the empty state when nothing matches', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      overrides: [rewardsDataSourceProvider.overrideWithValue(_EmptyRewards())],
    );
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_test',
            displayName: 'Test Explorer',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider)..go('/home');
    await tester.pumpAndSettle();
    unawaited(router.push(RewardsRoutes.store));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No rewards found.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(EmptyState), findsOneWidget);
  });
}

/// Fails the catalog once with NO_CONNECTION, then works.
class _FlakyRewards extends RewardsMockDataSource {
  _FlakyRewards() : super(delay: Duration.zero);

  var _failed = false;

  @override
  Future<Map<String, dynamic>> getRewards({
    String? category,
    required int page,
    required int limit,
  }) async {
    if (!_failed) {
      _failed = true;
      throw const AppException(code: ErrorCodes.noConnection);
    }
    return super.getRewards(category: category, page: page, limit: limit);
  }
}

class _EmptyRewards extends RewardsMockDataSource {
  _EmptyRewards() : super(delay: Duration.zero);

  @override
  Future<Map<String, dynamic>> getRewards({
    String? category,
    required int page,
    required int limit,
  }) async {
    final all = await super.getRewards(
      category: category,
      page: page,
      limit: limit,
    );
    return {...all, 'data': <Map<String, dynamic>>[]};
  }
}
