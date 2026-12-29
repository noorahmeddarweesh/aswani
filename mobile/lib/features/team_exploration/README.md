# Team Exploration

**Status:** screens done, mock + remote. Contract: SYENU Team Exploration +
Rewards Store API Contract, proposed v0.6. **Backend not built yet.**
**Owner:** Nourhan (review fixes: Noor Ahmed)

"+" > Team Exploration: explore Aswan with friends. A team has a leader and
members and runs one team quest at a time. Visits are not verified yet, so the
quest is completed with "Simulate completion" (leader only), and the screens
say so ("Simulation only", sample teams). The labels come from the API flags
(`is_sample`, `simulation_only`), never from fixed text.

## Screens and routes (`team_routes.dart`)

| Route | Screen | Calls |
|---|---|---|
| `/team` | Hub | `GET /teams/mine`, `GET /teams/quests` |
| `/team/create` | Create a team | `POST /teams` |
| `/team/find` | Find teams (search waits 300 ms) | `GET /teams?q=&page=&limit=` |
| `/team/{id}` | My team / public team | `GET /teams/{id}`, `POST /teams/{id}/join` |
| `/team/{id}/invite` | Invite | `GET /teams/{id}/invite-candidates`, `POST /teams/{id}/invitations` |
| `/team/{id}/quests` | Quest picker | `GET /teams/quests`, `POST /teams/{id}/quest` |
| `/team/{id}/quest` | Quest | `GET /teams/{id}/quest`, `POST /teams/{id}/quest/simulate-complete` |
| `/team/{id}/achievement` | Team achievement | response of `simulate-complete` |

## Layers

`data/` holds the DTOs and the two datasources, `domain/` the entities and the
repository, `presentation/` the Riverpod view models and the screens.
`teamDataSourceProvider` is the only mock/remote switch (`Env.useMocks`).
The app uses the real API by default, so until the backend has these endpoints
run it with `--dart-define=USE_MOCKS=true`.

## Mock

`TeamMockDataSource` follows the contract's shapes and rules (one active quest,
Team XP once, leader-only actions, `SIMULATION_DISABLED` when switched off).
Tests: `test/features/team_exploration/`.

## Known gap

Lists load the first page only (20 items); infinite scroll (guidelines,
section 9) is still to do.
