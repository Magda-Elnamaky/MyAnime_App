# MyAnime – Professional Kitsu API App

A Flutter anime browser built on the Section 7 starter project. It uses Kitsu's JSON:API endpoint and only the packages allowed by the assignment: `dio`, `go_router`, and `shared_preferences` (plus Flutter's standard packages).

## Features

- Null-safe Anime model with fallbacks (`N/A`, `No description`, image placeholder).
- One shared Dio client with base URL, headers and timeouts.
- API error details from `errors[0].detail`, including HTTP 400 and 406.
- Sparse fieldsets (`fields[anime]`) and canonical titles.
- 20-item pagination, `links.next`, loading guard, bottom loader, retry SnackBar and pull-to-refresh.
- Upcoming anime filter and text search with paged results.
- Multiple local accounts; login session persists between launches.
- Per-account favourites stored by anime ID and fetched from Kitsu in one request.
- Login, Home and Favourites pages with a navigation Drawer.
- No state-management package. Home and Favourites are normal `GoRoute` pages.

> Learning-project note: passwords are stored in `shared_preferences` only because the assignment asks us to practise local persistence. This is not secure authentication and must not be used in a production app.

## Run

```bash
flutter pub get
flutter analyze
flutter run
```

To build a release APK:

```bash
flutter build apk
```

APK output (after building locally):
`build/app/outputs/flutter-apk/app-release.apk`

## A6 – Release build / INTERNET permission

The original starter's `android/app/src/main/AndroidManifest.xml` did not declare the `INTERNET` permission. The permission existed only in `android/app/src/debug/AndroidManifest.xml`.

Android merges the debug manifest into a debug build, so the debug app had internet access and Kitsu requests worked. The release build does not include the debug-only manifest, so it could not access the network. The permission was added to the main manifest so both debug and release builds can access the API.

**Build verification:** this project was prepared in the source environment, but a Flutter SDK and Android build toolchain were not available there, so the release APK could not be built or run here. Run `flutter build apk` on a machine with Flutter and Android SDK installed, then install and verify the APK with internet enabled.

## Kitsu request testing (Golden Rule)

Before changing the app code, use VS Code's REST Client extension to send the requests in `kitsu.http` and inspect each response. Important checks:

- Request 10.1: upcoming anime can return `averageRating: null` and missing/null poster images.
- `page[limit]=25`: expect HTTP 400 and `Limit exceeds maximum page size of 20.`
- `Accept: application/json`: expect HTTP 406.
- `filter[id]=1,5,11`: returns the favourite anime in one request.

The execution environment used to prepare this project had no DNS/network access to `kitsu.app`, so the API requests could not be executed here. Please send them with REST Client before final verification; do not assume the live response was checked.

## Screenshots

Add a screenshot of each screen before submission:

- `screenshots/login.png`
- `screens/home.png`
- `screens/favourites.png`
- `screens/upcoming_fallbacks.png`
- `screens/search_no_results.png`

Create a `screenshots` folder and save your actual emulator/device screenshots there.

## Part C – Go vs Push

### 1. Test 1 (`context.go`): why did Home update? What did the console show?

`context.go("/fav")` replaces the current route, so Home is removed from the navigation stack.
When we return with `context.go("/home")`, GoRouter creates a new Home page.
The console prints `Home: initState` again, and the new Home reads the current favourite IDs from storage.

### 2. Test 2 (`context.push` / `pop`): why is the Home heart still filled? What did the console show?

`context.push("/fav")` puts Favourites above the existing Home page; Home stays mounted underneath.
Removing the favourite updates persistent storage and the Favourites screen, but the old Home State does not automatically reload its local favourite set.
Returning with `pop()` reveals that old Home instance, so `Home: initState` is not printed a second time.

### 3. Which screen is correct, and which is stale?

Favourites is correct because it loaded the current IDs and removed the anime from its own displayed list.
Home is showing an old local copy of the favourite IDs, so its filled heart is stale.

### 4. How can Test 2 be fixed with what we know? What is hard/ugly?

A simple fix is to make Favourites return a result with `Navigator.pop`, then await the result from `push` and reload favourites in Home.
Another option is to pass a callback to Favourites and call it after a change, or reload when Home becomes active.
These approaches require manually connecting the screens and remembering to refresh after every relevant change.

### 5. Would this scale to 10 screens?

Not very well: every screen would need callbacks, return values, or its own reload logic.
The more screens share favourites, the more connections and duplicated refresh code we must maintain.
A shared state-management solution is designed to keep one source of truth and notify all screens consistently.

## Screen recording checklist (1–2 minutes)

Record a short video showing:

1. Turn off internet, open Home, show the clear error and Retry.
2. Turn internet back on and load Upcoming; show rating/image fallbacks without a crash.
3. Search for a phrase with no matches and show `No results for "..."`.
4. Sign in as account A and favourite an anime; log out, sign in as account B and show its separate favourites.

## Code structure

- `api_client.dart` – shared Dio client and BaseOptions.
- `anime.dart` – null-safe model.
- `anime_service.dart` – Kitsu requests and JSON parsing.
- `api_exception.dart` – readable network/API errors.
- `auth_store.dart` – local accounts and per-user favourite IDs.
- `login_page.dart`, `home_page.dart`, `fav_page.dart` – screens.
- `anime_card.dart`, `app_drawer.dart` – reusable UI.
- `router.dart` – GoRouter routes and login redirect.
