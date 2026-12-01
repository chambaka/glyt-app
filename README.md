# GoLyt operations app

Flutter **operations** app for KIA and Zanzibar officers running the Kilimanjaro → Zanzibar luggage custody corridor.

Travellers do **not** use this app. They get a public tracking link from the API. Operations lead / read-only accounts use the Vue console (`glyt-admin-ui`).

## Stack

- Flutter / Dart
- Talks to `glyt-backend` at `/api/v1`
- Roles: `KIA_OFFICER`, `ZNZ_OFFICER` (admin/readonly are blocked at login)

## Run

1. Start MySQL + API from `glyt-backend` (`mvn spring-boot:run`).
2. From this folder:

```bash
flutter pub get
flutter run
```

On a physical phone, set **Server** on the login screen to your machine IP, e.g. `http://192.168.1.20:8080`.  
Android emulator: `http://10.0.2.2:8080`.

## Pilot accounts

Password: `Golyt#2026`

| Email | App |
| --- | --- |
| `kia@golyt.co.tz` | Ops app (KIA) |
| `znz@golyt.co.tz` | Ops app (Zanzibar) |
| `lead@golyt.co.tz` | Ops console only |
| `board@golyt.co.tz` | Ops console only |

Debug builds prefill the KIA pilot login. Release builds leave email/password empty.

## Officer flows

- **Home** — dashboard metrics, alerts, recent bags
- **Scan** — QR / bag ID → bag detail
- **Bags** — search; KIA can start intake
- **Menu (KIA)** — manifests, exceptions, reports
- **Menu (ZNZ)** — receiving, storage, collection, exceptions

Bag lifecycle: receive → seal → airline manifest/handover → ZNZ receive → store → ready → release.
