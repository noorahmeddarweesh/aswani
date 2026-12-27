import 'dart:ui';

import 'package:aswani/app.dart';
import 'package:aswani/shared/widgets/place_photo.dart';
import 'package:aswani/core/location/location_service.dart';
import 'package:aswani/core/config/retry_policy.dart';
import 'package:aswani/features/challenges/challenges_providers.dart';
import 'package:aswani/features/challenges/data/datasources/challenges_mock_datasource.dart';
import 'package:aswani/features/chatbot/chatbot_providers.dart';
import 'package:aswani/features/chatbot/data/datasources/chat_mock_datasource.dart';
import 'package:aswani/features/chatbot/data/datasources/itineraries_mock_datasource.dart';
import 'package:aswani/features/chatbot/data/datasources/recommendations_mock_datasource.dart';
import 'package:aswani/features/community/community_providers.dart';
import 'package:aswani/features/community/data/datasources/community_mock_datasource.dart';
import 'package:aswani/features/contributions/contributions_providers.dart';
import 'package:aswani/features/contributions/data/datasources/contributions_datasource.dart';
import 'package:aswani/features/contributions/data/datasources/contributions_mock_datasource.dart';
import 'package:aswani/features/culture/culture_providers.dart';
import 'package:aswani/features/hidden_gems/data/datasources/hidden_gems_mock_datasource.dart';
import 'package:aswani/features/hidden_gems/hidden_gems_providers.dart';
import 'package:aswani/features/leaderboard/data/datasources/leaderboard_mock_datasource.dart';
import 'package:aswani/features/leaderboard/leaderboard_providers.dart';
import 'package:aswani/features/local_hero/data/datasources/local_hero_mock_datasource.dart';
import 'package:aswani/features/local_hero/local_hero_providers.dart';
import 'package:aswani/features/local_guides/data/datasources/local_guides_mock_datasource.dart';
import 'package:aswani/features/local_guides/local_guides_providers.dart';
import 'package:aswani/features/notifications/data/datasources/notifications_datasource.dart';
import 'package:aswani/features/notifications/data/datasources/notifications_mock_datasource.dart';
import 'package:aswani/features/notifications/notifications_providers.dart';
import 'package:aswani/features/quiz/data/datasources/quiz_mock_datasource.dart';
import 'package:aswani/features/quiz/quiz_providers.dart';
import 'package:aswani/features/places/data/datasources/place_details_datasource.dart';
import 'package:aswani/features/places/data/datasources/place_details_mock_datasource.dart';
import 'package:aswani/features/places/place_details_providers.dart';
import 'package:aswani/features/profile/data/datasources/profile_mock_datasource.dart';
import 'package:aswani/features/profile/profile_providers.dart';
import 'package:aswani/features/culture/data/datasources/culture_mock_datasource.dart';
import 'package:aswani/core/network/connectivity.dart';
import 'package:aswani/features/auth/auth_providers.dart';
import 'package:aswani/features/auth/data/datasources/auth_mock_datasource.dart';
import 'package:aswani/features/passport/data/datasources/passport_mock_datasource.dart';
import 'package:aswani/features/passport/passport_providers.dart';
import 'package:aswani/features/personalization/data/datasources/preferences_mock_datasource.dart';
import 'package:aswani/features/personalization/personalization_providers.dart';
import 'package:aswani/features/places/data/datasources/places_mock_datasource.dart';
import 'package:aswani/features/places/places_providers.dart';
import 'package:aswani/features/travel_diary/data/datasources/travel_diary_mock_datasource.dart';
import 'package:aswani/features/travel_diary/travel_diary_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// Mock data sources without network delay, so tests run fast.
/// [network] drives the online/offline state; default: always online.
/// [placeDetails], [contributions] and [notifications] swap in another
/// source (e.g. one that fails), since a provider can only be overridden
/// once.
List<Override> fastMocks({
  Duration chatDelay = Duration.zero,
  Stream<bool>? network,
  PlaceDetailsDataSource? placeDetails,
  ContributionsDataSource? contributions,
  NotificationsDataSource? notifications,
  LocationService location = const UnsupportedLocationService(),
}) => [
  photoCatalogProvider.overrideWith((ref) async => PhotoCatalog([], false)),
  isOnlineProvider.overrideWith((ref) => network ?? Stream.value(true)),
  authDataSourceProvider.overrideWithValue(
    AuthMockDataSource(delay: Duration.zero),
  ),
  preferencesDataSourceProvider.overrideWithValue(
    PreferencesMockDataSource(delay: Duration.zero),
  ),
  placesDataSourceProvider.overrideWithValue(
    PlacesMockDataSource(delay: Duration.zero),
  ),
  chatDataSourceProvider.overrideWithValue(
    ChatMockDataSource(delay: chatDelay),
  ),
  recommendationsDataSourceProvider.overrideWithValue(
    RecommendationsMockDataSource(delay: Duration.zero),
  ),
  itinerariesDataSourceProvider.overrideWithValue(
    ItinerariesMockDataSource(delay: Duration.zero),
  ),
  communityDataSourceProvider.overrideWithValue(
    CommunityMockDataSource(delay: Duration.zero),
  ),
  cultureDataSourceProvider.overrideWithValue(
    CultureMockDataSource(delay: Duration.zero),
  ),
  contributionsDataSourceProvider.overrideWithValue(
    contributions ?? ContributionsMockDataSource(delay: Duration.zero),
  ),
  profileDataSourceProvider.overrideWithValue(
    ProfileMockDataSource(delay: Duration.zero),
  ),
  placeDetailsDataSourceProvider.overrideWithValue(
    placeDetails ?? PlaceDetailsMockDataSource(delay: Duration.zero),
  ),
  localGuidesDataSourceProvider.overrideWithValue(
    LocalGuidesMockDataSource(delay: Duration.zero),
  ),
  notificationsDataSourceProvider.overrideWithValue(
    notifications ?? NotificationsMockDataSource(delay: Duration.zero),
  ),
  quizDataSourceProvider.overrideWithValue(
    QuizMockDataSource(delay: Duration.zero),
  ),
  challengesDataSourceProvider.overrideWithValue(
    ChallengesMockDataSource(delay: Duration.zero),
  ),
  passportDataSourceProvider.overrideWithValue(
    PassportMockDataSource(delay: Duration.zero),
  ),
  hiddenGemsDataSourceProvider.overrideWithValue(
    HiddenGemsMockDataSource(delay: Duration.zero),
  ),
  travelDiaryDataSourceProvider.overrideWithValue(
    TravelDiaryMockDataSource(delay: Duration.zero),
  ),
  leaderboardDataSourceProvider.overrideWithValue(
    LeaderboardMockDataSource(delay: Duration.zero, meName: 'Laila Hassan'),
  ),
  localHeroDataSourceProvider.overrideWithValue(
    LocalHeroMockDataSource(delay: Duration.zero),
  ),
  // No location plugin in tests; check-in tests pass their own fake.
  locationServiceProvider.overrideWithValue(location),
];

/// Pumps the whole app on a phone-sized screen and returns its container.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  List<Override>? mocks,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  reduceMotion(tester);
  final container = ProviderContainer(
    retry: noAutoRetry,
    overrides: [...mocks ?? fastMocks(), ...overrides],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const AswaniApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Looping animations (carousel, shimmer) never settle, so widget tests run
/// with the system "reduce motion" setting on, exactly as a user could.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
