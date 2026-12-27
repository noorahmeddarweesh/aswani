# Aswan place photos

## What changes in the app

Explore, Home place cards, place details, saved-place tiles, AI suggestions, itinerary stops, the add-stop sheet, report summaries, passport stamps and revealed destinations can use the shared photo resolver. The discovery menu keeps hidden destinations concealed. User uploads, private diaries, guide portraits and community posts are excluded from name matching. Existing editorial hero carousels, illustrations and story art remain separate.

The app requests `GET /api/places/photos/catalog` once per provider container. It uses the same base URL as the rest of the app. Exact matches ignore case, spaces, punctuation and Arabic vowel marks. An alias associated with two different pictures is treated as ambiguous. The source credit appears on the image, with a separate link on the detail page. If a lookup fails, the app keeps an existing asset or shows a placeholder. It suppresses generic Unsplash and Picsum stock images on named place cards. A new app and the corresponding backend must both be running to see the catalog. No database migration is needed.

## Free catalog

Run `python -m scripts.refresh_place_photos` from the backend folder. It looks up geotagged pages in English and Arabic near Aswan and Abu Simbel, reads titles and redirects, then requests Commons metadata. The small list in `scripts/reviewed_commons.json` adds file titles selected from a Commons search when an article's primary image lacks a usable credit. The app contains no per-venue URL table. Inspect `app/place_photos.json` for the resulting sources and credits. Review the photographs and alias matches before a public release. Restart the backend after refreshing its catalog.

The local snapshot contains 36 credited media records and 154 normalized aliases. Seven of the 1,087 workbook rows match by name. Those include two rows representing Kitchener's Island and its botanical garden. The four original demo places also have matches. Some files are historic depictions. The index is intentionally conservative. A matching place name alone cannot establish authenticity for branches or unrelated places with similar names.

See [MediaWiki geosearch](https://www.mediawiki.org/wiki/API:Geosearch), [image metadata](https://www.mediawiki.org/wiki/API:Imageinfo), and [Commons reuse guidance](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia). The URL, source page, photographer and license of each item travel with its catalog entry. No image binaries are embedded in the catalog.

## Optional venue lookup

The workbook has 1,087 distinct Google Place IDs. A separate Places API (New) key is required for this route. No key is included, and no billable lookup was used during this review. Set a billing limit or quota and review Google's attribution requirements before enabling it. Restrict the key to the backend and Places API. Set `GOOGLE_PLACES_API_KEY` only in the backend environment. Leave it empty to disable the provider. Do not reuse the Gemini key.

For a signed-in user with no free match, the app requests `GET /api/places/{place_id}/photo`. The server resolves the provider ID from the application database. It requests the first available photo and its author information and returns a temporary image URI without the API key. The endpoint limits requests to 30 per minute per limiter key. It does not persist photo references. Scrolling to additional venues can incur additional requests. Revisit attribution layout on small cards, terms of use and privacy disclosures before enabling this in a distributed build. A provider may have no usable photo even when an ID exists.

[Google Place Photos](https://developers.google.com/maps/documentation/places/web-service/place-photos) · [Places attribution and usage policies](https://developers.google.com/maps/documentation/places/web-service/policies)

## Checks

Run `python -m pytest tests/test_place_photos.py` from backend using a disposable database URL. From mobile, run `flutter test test/shared/place_photo_test.dart`. The paid provider is tested with simulated HTTP responses. The free catalog uses real Wikimedia metadata. Use `python -m scripts.audit_photos ../ml/data/places.csv` to reproduce coverage after preparing the training snapshot.
