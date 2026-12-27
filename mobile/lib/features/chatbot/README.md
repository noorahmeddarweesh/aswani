# Smart Syenu

The Home card opens `/ai`. The feature supports interest-based recommendations, conversation history, chat, and itinerary editing with directions in Google Maps.

Run the backend and import the recommendation workbook as described in [the setup guide](../../../../docs/sprint3.md). The Flutter app uses the real API by default. Pass `--dart-define=USE_MOCKS=true` for an offline demo.

To exercise the API with the app's data sources, set `ASWANI_TEST_TOKEN_FILE` to a disposable account's access-token file and run `flutter test --dart-define=BASE_URL=http://127.0.0.1:8000/api test/live_ai_test.dart` from `mobile`. The tests create conversations and an itinerary and may incur Gemini usage.
