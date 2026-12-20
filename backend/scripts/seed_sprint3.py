"""Load bilingual catalog content from the Flutter Sprint 3 fixtures."""

import argparse
import json
from pathlib import Path

from sqlalchemy.orm import Session

from app.db.models import (
    Challenge,
    ChallengePlace,
    Gem,
    GemClue,
    HeroMilestone,
    Place,
    Quiz,
    QuizOption,
    QuizQuestion,
    Stamp,
    Team,
)
from app.db.session import SessionLocal


def seed(db: Session, *, sample_codes: bool = False):
    data = json.loads(
        Path(__file__).with_name("sprint3.json").read_text(encoding="utf-8")
    )
    for order, quiz in enumerate(data["quizzes"]):
        questions = quiz.pop("questions")
        db.merge(Quiz(**quiz, sort_order=order))
        db.flush()
        for i, question in enumerate(questions):
            options = question.pop("options")
            db.merge(QuizQuestion(**question, quiz_id=quiz["id"], sort_order=i))
            db.flush()
            for j, option in enumerate(options):
                db.merge(QuizOption(**option, question_id=question["id"], sort_order=j))
    for order, challenge in enumerate(data["challenges"]):
        places = challenge.pop("places")
        db.merge(Challenge(**challenge, sort_order=order))
        db.flush()
        for pid in places:
            if db.get(Place, pid) is None:
                raise ValueError(
                    f"Missing Sprint 2 place {pid}. Load the places catalog first."
                )
            db.merge(ChallengePlace(challenge_id=challenge["id"], place_id=pid))
    for order, gem in enumerate(data["gems"]):
        clues = gem.pop("clues")
        row = db.merge(Gem(**gem, sort_order=order))
        if sample_codes and not row.code:
            row.code = "SYENU-" + row.id.upper().replace("_", "-")
        db.flush()
        for pos, (en, ar) in enumerate(clues, 1):
            db.merge(
                GemClue(
                    id=f"{row.id}-c{pos}",
                    gem_id=row.id,
                    position=pos,
                    text_en=en,
                    text_ar=ar,
                )
            )
    for order, stamp in enumerate(data["stamps"]):
        row = db.merge(Stamp(**stamp, sort_order=order))
        if sample_codes and not row.code and not row.gem_id:
            row.code = "SYENU-" + row.label.replace(" ", "")
    for key, en, ar, points in [
        ("newcomer", "Newcomer", "وافد جديد", 0),
        ("helping_hand", "Helping hand", "يد عون", 50),
        ("local_expert", "Local Expert", "الخبير المحلي", 250),
        ("aswan_guardian", "Aswan Guardian", "حارس أسوان", 500),
    ]:
        db.merge(HeroMilestone(id=key, title_en=en, title_ar=ar, points=points))
    db.merge(Team(id="team_nile", name="Nile Wanderers"))
    db.merge(Team(id="team_philae", name="Philae Explorers"))
    db.commit()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--sample-codes",
        action="store_true",
        help="Use predictable Flutter fixture codes in a disposable environment only",
    )
    with SessionLocal() as db:
        seed(db, sample_codes=parser.parse_args().sample_codes)
