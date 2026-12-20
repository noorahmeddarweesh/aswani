# Daily & Weekly Challenges (Discovery Quests)

**Status:** done (Sprint 3), mock + remote (contract v0.4 proposal,
Challenges).
**Owner:** Noor Ahmed

"+" > Discovery Quests: today's and this week's challenges, each with an
action to log (visit a place, add a photo, write a review), then a reward
to claim once.

Flow per challenge: Not started > Start > In progress (log the action until
`progress == target`) > Completed > Claim > Claimed. A challenge past
`ends_at` is Expired.

Rules (checked here, and again by the server):

- Review: 20 to 500 characters (spaces at the ends do not count).
- Photo: one jpg, png or webp photo, 5 MB at most.
- Visit: one of the places the challenge suggests.
- The reward is claimed once (a second claim is `409 ALREADY_CLAIMED`).
