import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/chat_screen.dart';
import 'presentation/screens/itinerary_screen.dart';
import 'presentation/screens/smart_syenu_screen.dart';
import 'presentation/screens/suggestions_screen.dart';

abstract final class ChatbotRoutes {
  static const String landing = '/ai';

  static String suggestions(String interest) =>
      '/ai/suggestions?interest=${Uri.encodeQueryComponent(interest)}';

  static String itinerary(String id) =>
      '/ai/itinerary/${Uri.encodeComponent(id)}';

  static String chat({
    String? conversationId,
    String? initialMessage,
    String? intent,
  }) => Uri(
    path: '/ai/chat',
    queryParameters: {
      'conversation_id': ?conversationId,
      'initial_message': ?initialMessage,
      'intent': ?intent,
    },
  ).toString();
}

final List<RouteBase> chatbotNavRoutes = [
  GoRoute(
    path: ChatbotRoutes.landing,
    pageBuilder: (_, state) => appPage(state, const SmartSyenuScreen()),
  ),
  GoRoute(
    path: '/ai/suggestions',
    pageBuilder: (_, state) => appPage(
      state,
      SuggestionsScreen(
        interest: state.uri.queryParameters['interest'] ?? 'history',
      ),
    ),
  ),
  GoRoute(
    path: '/ai/itinerary/:id',
    pageBuilder: (_, state) =>
        appPage(state, ItineraryScreen(id: state.pathParameters['id']!)),
  ),
];

// Give the conversation its own keyboard inset, outside the tab scaffold.
final List<RouteBase> chatbotRootRoutes = [
  GoRoute(
    path: '/ai/chat',
    pageBuilder: (_, state) => appPage(
      state,
      ChatScreen(
        conversationId: state.uri.queryParameters['conversation_id'],
        initialMessage: state.uri.queryParameters['initial_message'],
        intent: state.uri.queryParameters['intent'],
      ),
    ),
  ),
];
