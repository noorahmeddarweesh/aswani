# Branding

The SYENU crest from the designer ("SYENU Egyptian Nile Crest Final"),
cut out and placed on each image at the right size. To change it, keep the
same file names and sizes, then run:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Do not commit the `web/` changes the splash generator makes.

| File | Size | Notes |
|---|---|---|
| `app_icon.png` | 1024×1024, no transparency | iOS + legacy Android icon: the crest on white |
| `app_icon_foreground.png` | 1024×1024, transparent | Android adaptive icon on Deep Blue; the generator adds a 16% inset |
| `splash_logo.png` | 1152×1152, transparent | Splash logo; kept inside the circle Android 12+ crops to (2/3 of the size) |

The in-app logo is `assets/images/branding/syenu_crest.png` (see `BrandLogo`).
