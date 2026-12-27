# Local review plan

1. Expose the saved light/dark preference in Arabic and English. Shape the bottom bar around the discovery button while retaining touch targets, rotation, and the tablet rail.
2. Resolve public place photos by name and location, with source and license links, without replacing user uploads. Measure coverage and record ambiguous or missing results.
3. Train a supervised classifier on the five place categories in the Aswan workbook. Compare name-only models with a majority baseline. Exclude tags because they may repeat the category. Use grouped validation, export a model and notebook, and document provenance, leakage risks, errors and limits.
4. Run automated checks and prepare a local demonstration. Leave commits, remote builds, and hosted data untouched.

## Review materials

- Open the [app previews](../review/index.html) to compare both themes and the phone navigation bar.
- See the [photo gallery](../review/photos.html) and [provider setup](place-photos.md). All 36 image URLs responded during testing. Name matching covers 7 of 1,087 workbook records. A working URL alone cannot establish that a photo depicts the correct place.
- Open the [offline model demo](../ml/Committee.html), [executed notebook](../ml/Aswan.html) and [reproduction guide](../ml/README.md). The classifier correctly categorized 143 of 218 held-out records. The majority baseline classified 91 correctly.
