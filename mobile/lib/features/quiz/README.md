# Aswan Quiz

**Status:** done (Sprint 3), mock + remote (contract v0.4 proposal, Quiz).
**Owner:** Noor Ahmed

Short quizzes about Aswan: a hub (your progress, a featured quiz, categories,
recent results), a quiz intro, the questions one at a time with an
explanation after each answer, the result and a review of every answer.

Rules (the server is the judge; the mock follows them):

- The app never receives the right answers in advance: each answer is
  checked with `POST /quizzes/{id}/check`.
- An answer must be chosen before Check; it cannot change after Check.
- 20 XP per right answer. Only the best score of a quiz counts: a retake
  earns only the XP above the previous best (no duplicate rewards).
