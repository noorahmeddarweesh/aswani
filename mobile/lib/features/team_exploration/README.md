# Team Exploration

Team Exploration keeps its API contract in `data/`, domain models and
repository in `domain/`, and routes, Riverpod view models, and screens in
`presentation/`. The provider is the only mock/remote switch.

The mock datasource implements the team, invitation, quest, and completion
rules in memory. Its sample public teams and quests are illustrative and last
for the current app session; the remote datasource uses the authenticated API
client for the same endpoints.

The hub, create-team, and find-team screens are implemented. Team detail,
invite, team quests, active quest, and achievement routes currently use
consistent empty placeholders for follow-up work.
