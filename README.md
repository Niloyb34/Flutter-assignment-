# ShopCat — Flutter API Integration with CRUD & Local Cache

A Flutter app built for the **Mobile Application Development with Flutter**
assignment: *"Build a Flutter App Using a Public REST API"*.

## API Used

**[Fake Store API](https://fakestoreapi.com)** — a free, public JSON REST API
for e-commerce product data.

- `GET /products` — list all products
- `GET /products/:id` — single product detail
- `POST /products` — create (simulated server-side; response is echoed back but not actually persisted, so this app also mirrors every write into local storage)
- `PUT /products/:id` — update
- `DELETE /products/:id` — delete

It was chosen because it returns clean JSON, requires no API key, and
supports every CRUD verb — meeting the assignment's "bonus if it supports
Create, Update, Delete" criterion.

## Features

- **Splash Screen** with animated logo, auto-navigates to Home
- **Home Screen** — product list with image, title, category, price, rating
- **Search** — debounced (350ms) live search by title/category
- **Category filter chips**
- **Detail Screen** — full description, image, rating, favorite toggle
- **Full CRUD** — Add / Edit / Delete products, backed by the real API
  when reachable and always mirrored to local storage
- **Local Cache (Hive)** — the entire catalogue is cached after every
  successful fetch; the app remains fully usable offline (list, detail,
  add/edit/delete all work without a connection)
- **Pagination** — simulated client-side pagination (8 items/page) with
  infinite scroll, since Fake Store API has no server-side paging
- **Error Handling** — dedicated states for no-internet, API failure,
  empty results, and loading, each with a retry action
- **Pull-to-Refresh** on the product list
- **Responsive UI** — single-column list on phones, 2–3 column grid on
  tablets/wide screens (breakpoints at 600px / 900px)
- **Bonus:** Dark Mode toggle, Favorite items, Offline mode, Infinite
  scrolling, Pull-to-Refresh, Debounced Search, Repository Pattern,
  clean layered architecture

## Packages Used

| Package | Purpose |
|---|---|
| `http` | REST API calls |
| `provider` | State management |
| `hive` / `hive_flutter` | Local offline cache |
| `path_provider` | Hive storage path resolution |
| `cached_network_image` | Image loading & caching |
| `connectivity_plus` | Network status detection |

## Architecture

```
lib/
│
├── core/                     # theme, constants
├── data/
│   ├── model/                # Product model (JSON <-> Dart)
│   ├── datasource/           # RemoteDataSource (http), LocalDataSource (Hive)
│   └── repository/           # ProductRepository — single source of truth,
│                              # decides network vs. cache, keeps both in sync
├── presentation/
│   ├── screens/               # Splash, Home, Detail, Add/Edit
│   └── widgets/                # ProductCard, SearchBar, Loading/Error/Empty states
├── providers/                 # ProductProvider (ChangeNotifier) — UI state,
│                              # search, filters, pagination, CRUD orchestration
├── services/                  # ConnectivityService
└── main.dart
```

This follows a simple **Repository Pattern** with clean separation of
concerns: screens never call `http` or `Hive` directly — they only read
from `ProductProvider`, which delegates all data decisions to
`ProductRepository`.

## How to Run

1. Install [Flutter](https://docs.flutter.dev/get-started/install) — a
   recent stable channel is recommended (Flutter 3.27+ / Dart 3+, for
   the Material 3 theming APIs used in `core/app_theme.dart`).
2. Get dependencies:
   ```bash
   flutter pub get
   ```
3. Run on a connected device / emulator:
   ```bash
   flutter run
   ```
4. Build a release APK:
   ```bash
   flutter build apk --release
   ```
   The APK will be at `build/app/outputs/flutter-apk/app-release.apk`.

## Screenshots

> Add screenshots here after running the app, e.g.:
>
> `screenshots/splash.png` · `screenshots/home.png` ·
> `screenshots/detail.png` · `screenshots/add_edit.png` ·
> `screenshots/offline.png`

## Notes on CRUD Behavior

Fake Store API does not actually persist writes on its backend (a known
limitation of this free test API — every `POST` returns a fake `id: 21`
and every `PUT`/`DELETE` responds with the payload you sent, without
changing server state). To make CRUD feel real and durable for grading
and demo purposes, every create/update/delete is also applied to the
local Hive cache, which is what the UI actually reads from. This matches
the assignment's own fallback instruction: *"If API is Read-only → Store
data locally and perform CRUD locally."*
