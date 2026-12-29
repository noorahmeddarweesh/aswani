# Rewards Store

**Status:** screens done, mock + remote. Contract: SYENU Team Exploration +
Rewards Store API Contract, proposed v0.6. **Backend not built yet.**
**Owner:** Nourhan (review fixes: Noor Ahmed)

"+" > Rewards Store: spend SYENU Coins on rewards. There is no real business
partnership yet, so every reward is a demo offer, the balance is a demo
balance and codes start with `DEMO-SYENU-`. The labels come from the API flags
(`is_demo`, `is_demo_balance`), never from fixed text.

## Screens and routes (`rewards_routes.dart`)

| Route | Screen | Calls |
|---|---|---|
| `/rewards` | Store | `GET /rewards/summary`, `GET /rewards?category=&page=&limit=` |
| `/rewards/item/{id}` | Reward detail | `GET /rewards/{id}` |
| `/rewards/item/{id}/review` | Review your reward | none (balance and cost already loaded) |
| `/rewards/ready` | Your reward is ready | response of `POST /rewards/{id}/redeem` |
| `/rewards/mine` | My rewards (Active / Used / Expired) | `GET /rewards/redemptions?status=`, `POST /rewards/redemptions/{id}/use` |

`POST /rewards/{id}/redeem` sends an `Idempotency-Key`, so a double tap or a
retry never charges twice.

## Layers

`data/` holds the DTOs and the two datasources, `domain/` the entities and the
repository, `presentation/` the Riverpod view models and the screens.
`rewardsDataSourceProvider` is the only mock/remote switch (`Env.useMocks`).
The app uses the real API by default, so until the backend has these endpoints
run it with `--dart-define=USE_MOCKS=true`.

## Mock

`RewardsMockDataSource` starts at 600 coins, deducts once per redemption and
follows the contract's error codes. Tests: `test/features/rewards/`.

## Known gap

Lists load the first page only (20 items); infinite scroll (guidelines,
section 9) is still to do.
