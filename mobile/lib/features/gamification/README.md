# Gamification

**Status:** in progress. Done: the "+" discovery menu (Sprint 3).
**Owner:** Noor Ahmed

GPS check-ins, explorer badges, points, partner vouchers.

## Where things go

| Folder | Put here |
| --- | --- |
| `data/models/` | DTOs exactly like the API contract (`gamification_*_dto.dart`) |
| `data/datasources/` | `gamification_remote_datasource.dart` (dio) and `gamification_mock_datasource.dart` |
| `data/mappers/` | DTO to Entity conversion, one place only |
| `data/repositories/` | `gamification_repository_impl.dart` |
| `domain/entities/` | Clean app models (camelCase, immutable) |
| `domain/repositories/` | Abstract `GamificationRepository`: the interface the UI depends on |
| `presentation/screens/` | One file per screen |
| `presentation/widgets/` | Widgets used only by this feature |
| `presentation/viewmodels/` | One Riverpod Notifier per screen |

Delete the `.gitkeep` file in a folder when you add the first real file to it.
Read `docs/ARCHITECTURE.md` before starting.
