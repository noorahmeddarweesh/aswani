# Sprint 3 backend handoff

[API contract](api-contract/gamification-v0.4.yaml) · [Catalog](../backend/scripts/sprint3.json) · [Flutter integration test](../mobile/test/live_sprint3_test.dart)

## Initialize a new database or upgrade Sprint 2

Run commands from `backend`. Verify the target database before running migrations.

1. Run `python -m alembic current`. Supported starting points include Sprint 2 (`242667d3c9c9`), Sprint 3 RLS (`c431e3196c12`) and user language (`4c8f2b1e9a01`). Back up the database. For a new installation, start with an empty database. Sprint 2 now extends the Sprint 1 tables in place. Never stamp a missing schema.
2. In Supabase Storage create a **private** bucket named `diary-private`. Keep the existing image bucket for other uploads. The backend uses the existing service credentials. Diary links last one hour. Refresh the memory to obtain fresh links. Removed images are deleted after commit, with cleanup failures logged.
3. Run `python -m alembic upgrade head`. Alembic applies the missing revisions for the 20 Sprint 3 tables, RLS and the optional user language column, then joins both revision histories. Verify `python -m alembic current` and `python -m alembic heads` both report `2f2e5a441583`. The application database role needs server-side access to the protected tables.
4. For demo environments, run `python -m scripts.seed_sprint2` after running `python -m scripts.seed` to add guides, a highlight and ranked stories. Verify that the existing places include `philae`, `elephantine`, `nubian-museum`, and `nubian-village`. Run `python -m scripts.seed_sprint3`. Re-running refreshes catalog rows and preserves user progress and configured check-in codes. The seed includes 6 quizzes, 6 challenges, 12 stamps, 4 gems, 4 milestones and 2 teams. Images use Flutter asset paths.
5. Provision venue codes in the server-only stamp and gem records. GPS works without codes. Only use `--sample-codes` in disposable environments. The demo override is rejected. Rate limiting is per user per API process across check-ins.
6. Start FastAPI with `python -m uvicorn main:app`. Run Flutter from `mobile` with `flutter run --dart-define=USE_MOCKS=false --dart-define=BASE_URL=http://127.0.0.1:8000/api` for a local desktop or web client. Use the host address reachable by your device. The app defaults to the real API. Use `--dart-define=USE_MOCKS=true` for offline demos.

## AI recommendations

After migrating, run `python -m scripts.seed_recommendation_data --file "path/to/final_datasets.xlsx"` from `backend` with the original workbook. It reads the Aswan Recommendation Knowledge sheet. Configure `GEMINI_API_KEY` in the backend environment for generated chat replies. The Smart SYENU entry on Home opens suggestions, chat and trip planning.

`GET /api/ai/recommendations` accepts optional `interest` (history, nature, nubian, food, activities), `q` for literal place-name search, and `page` and `limit`. Omit interest for Picked for you. The endpoint uses the signed-in account and the request language. Onboarding supports `purpose=studying`, `companions=family` or `kids`, and `wheelchair` in needs. Wheelchair filtering requires an explicit Yes in the dataset.

The backend scores all eligible places before pagination. It uses interest tags, onboarding answers, editorial flags, tags from bookmarked places, and exact place-name matches from stamps and diary visits. Visit records and bookmark IDs stay local. Only the top 20 candidates go to Gemini for reranking and explanations. Ranking and chat try Flash-Lite first when configured. The standalone itinerary generator retains the configured model order. Each result includes `reason_source` (`gemini` or `local`). Missing or invalid explanations and results beyond the shortlist use localized local reasons.

Each worker caches up to 256 successful shortlist rankings for five minutes, keyed by account, language, filters, preferences and ordered candidate context. Changes to those inputs or cache expiry can change page order. Local scoring and bookmark state are recomputed per request. Run `python -m pytest tests/test_ai.py` in `backend` to exercise the ranking without live credentials.

## Rules

- Language defaults to English. Saving a language in settings does not complete onboarding.
- Check-ins accept top-level latitude and longitude or a nested location object containing both. Mixing the two formats returns 422.

- Server events create in-app notifications when the user's notifications are enabled. No scheduled jobs or external push delivery are included.
- Quiz XP is 20 per newly correct answer above the previous best. Passport ranks advance every 400 XP through rank six. Hidden gem check-ins also collect the linked stamp without a second award.
- Dates use Cairo time. Weekly periods begin Monday. Completed challenges remain claimable after the window closes.
- Leaderboards use first names and avatars, with the best 50 and the caller's own entry. Team membership is managed in the database.
- Review pending submissions with `python -m scripts.review_contribution accept ID` or `python -m scripts.review_contribution reject ID`. Each accepted contribution earns 50 reputation points once, including after edits.

## Verification

Use an isolated test database for pytest. Several older tests drop and recreate tables. For example, set `DATABASE_URL` to a fresh disposable SQLite file and disable external service credentials in the test process. Run `python -m pytest`. Test migrations and concurrent claims on PostgreSQL.

For a live client test, point the API at a locally seeded disposable database. Register a fresh test user and set `ASWANI_SPRINT3_TOKEN_FILE` to a local file containing that user's access token. From `mobile` run the following command. It earns rewards, creates and deletes a diary memory and clears the test user's notifications.

```sh
flutter test --no-pub --dart-define=USE_MOCKS=false --dart-define=BASE_URL=http://127.0.0.1:8000/api test/live_sprint3_test.dart
```
