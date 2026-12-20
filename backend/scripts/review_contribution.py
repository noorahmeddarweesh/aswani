import sys

from app.db.session import SessionLocal
from app.services import reputation_service as rs


def main() -> None:
    if len(sys.argv) != 3 or sys.argv[1] not in ("accept", "reject"):
        sys.exit(
            "usage: python -m scripts.review_contribution accept|reject <contribution_id>"
        )

    action, cid = sys.argv[1], sys.argv[2]
    with SessionLocal() as db:
        try:
            (rs.accept_contribution if action == "accept" else rs.reject_contribution)(
                db, cid
            )

        except ValueError as e:
            sys.exit(f"error: {e}")
    print("done:", action, cid)


if __name__ == "__main__":
    main()
