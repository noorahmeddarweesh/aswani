from typing import Literal

Lang = Literal["ar", "en", "fr", "de", "it", "es"]
Specialty = Literal[
    "nubian_culture", "historical_sites", "nile", "photography", "local_experiences"
]
GuideDuration = Literal["few_hours", "one_day", "multiple_days"]
RequestDuration = Literal["few_hours", "one_day", "two_days", "three_days", "custom"]
ReportReason = Literal[
    "not_exist",
    "permanently_closed",
    "temporarily_closed",
    "incorrect_location",
    "incorrect_information",
    "other",
]
PostCategory = Literal["local_experience", "nubian", "nile", "food", "other"]
ContributionCategory = Literal[
    "restaurant", "cafe", "entertainment", "maintenance", "clinic", "other"
]
Theme = Literal["nubian_heritage", "ancient_history", "traditions", "arts_crafts"]


def dedupe(items: list | None) -> list:
    """Remove duplicates while keeping order."""
    return list(dict.fromkeys(items or []))


StampCategory = Literal[
    "temples", "museums", "islands", "local_experiences", "hidden_places"
]
LeaderBoard = Literal["explorers", "contributors", "teams"]
LeaderPeriod = Literal["weekly", "monthly", "all_time"]
MemoryTag = Literal["nile", "culture", "history", "slow_moments"]
