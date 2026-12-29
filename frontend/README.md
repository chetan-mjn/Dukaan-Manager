# Dukaan Manager Flutter app

Android-first Flutter client for the FastAPI backend in the repository root.

## Run locally

Start PostgreSQL and the backend from the repository root:

```powershell
.\.venv\Scripts\Activate.ps1
alembic upgrade head
uvicorn app.main:app --host 127.0.0.1 --port 8000
```

For a physical Android phone connected over USB with USB debugging enabled,
forward the backend port from the phone to the laptop:

```powershell
adb reverse tcp:8000 tcp:8000
```

Then from this directory run:

```powershell
flutter pub get
flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Get `<device-id>` from `flutter devices`. USB port forwarding requires the
`adb reverse` command to remain configured; repeat it after reconnecting the
phone. Alternatively, pass the laptop's reachable LAN address, such as
`http://192.168.1.20:8000`, and bind the backend to `0.0.0.0`; allow the port
through the development firewall and keep both devices on the same network.
Android emulators use `http://10.0.2.2:8000`.

`API_BASE_URL` is a build-time configuration value, not a secret. If it is
missing or invalid, the app provides a backend setup screen and verifies the
FastAPI root endpoint before continuing. Debug builds allow local HTTP; release
deployments should use HTTPS. Never put credentials or backend `.env` values in
Flutter assets or source code.

## Checks

```powershell
flutter analyze
flutter test
flutter build apk --debug --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Authentication, current user/shop retrieval, catalogue, inventory, sales,
purchases, customers, suppliers, reports, and settings use the existing FastAPI
contracts. Product price values are sent as decimal strings and `shop_id` is
always assigned by the authenticated backend user.

## Barcode scanning

Product forms and sale entry can scan EAN-13, EAN-8, UPC-A, UPC-E, Code 128,
and Code 39 barcodes using the device camera. Android asks for camera access
when scanning starts; allow it in the system prompt or in the app's camera
permissions in Settings. Product lookups use the configured backend and the
signed-in shop. Manual barcode entry and lookup remain available when camera
scanning is unsupported or permission is denied.

## Structure

- `lib/app/`: app bootstrap, route guard, adaptive app shell.
- `lib/core/`: configuration, API transport/errors, secure auth token storage,
  design tokens, and shared widgets.
- `lib/features/`: authentication UI and app destinations organized by feature.
- `test/`: configuration and widget tests.
