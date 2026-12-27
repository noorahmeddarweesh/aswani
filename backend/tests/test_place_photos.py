from unittest.mock import MagicMock

from app.services import place_photos as photos


def test_catalog_has_credited_photos():
    rows = photos.catalog()
    assert rows
    for row in rows:
        assert row["author"] and row["license"] and row["names"]
        assert row["source"].startswith("https://commons.wikimedia.org/wiki/File:")
        assert row["url"].startswith(("https://upload.wikimedia.org/", "https://thumb.wikimedia.org/"))


def test_provider_disabled_by_default(monkeypatch):
    monkeypatch.setattr(photos.settings, "GOOGLE_PLACES_API_KEY", "")
    db = MagicMock()
    assert photos.venue_photo(db, "unknown") is None
    db.scalar.assert_not_called()


def test_provider_uses_only_matching_id_and_no_key_in_result(monkeypatch):
    monkeypatch.setattr(photos.settings, "GOOGLE_PLACES_API_KEY", "test-secret")
    db = MagicMock()
    db.scalar.return_value = "ChIJexample"
    client = MagicMock()
    monkeypatch.setattr(photos.httpx, "Client", lambda **_: client)
    get = client.__enter__.return_value.get
    get.return_value.json.side_effect = [
        {"photos": [{"name": "places/other/photos/file"}]},
        {"photos": [{"name": "places/ChIJexample/photos/abc",
                     "authorAttributions": [{"displayName": "Test", "uri": "https://maps.google.com/"}]}]},
        {"photoUri": "https://lh3.googleusercontent.com/photo"},
    ]
    assert photos.venue_photo(db, "p") is None
    result = photos.venue_photo(db, "p")
    assert get.call_count == 3
    assert result["author"] == "Test" and "test-secret" not in str(result)
