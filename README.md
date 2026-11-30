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

## A6 – Release Build / INTERNET Permission

The original starter's `android/app/src/main/AndroidManifest.xml` did not declare the `INTERNET` permission. The permission existed only in `android/app/src/debug/AndroidManifest.xml`.

Android merges the debug manifest into a debug build, so the debug app had internet access and Kitsu requests worked. The release build does not include the debug-only manifest, so it could not access the network. The permission was added to the main manifest so both debug and release builds can access the API.

**Build verification:** Run `flutter build apk` on a machine with Flutter and Android SDK installed, then install and verify the APK with internet enabled. Confirm that anime data loads correctly in the release version.

## Kitsu Request Testing (Golden Rule)

Before changing the app code, use VS Code's REST Client extension to send the requests in `kitsu.http` and inspect each response.

Important checks:

- Request 10.1: upcoming anime can return `averageRating: null` and missing/null poster images.
- `page[limit]=25`: expect HTTP 400 and `Limit exceeds maximum page size of 20.`
- `Accept: application/json`: expect HTTP 406.
- `filter[id]=1,5,11`: returns the favourite anime in one request.

The execution environment used to prepare this project had no DNS/network access to `kitsu.app`, so the API requests could not be executed there. Please send them with REST Client before final verification.

## Screenshots

### Login

![Login Screen](screenshots/login.png)

### Home

![Home Screen](screenshots/home.png)

### Favourites

![Favourites Screen](screenshots/favourites.png)


### Search – No Results

![Search ](screenshots/search.png)

## Part C – Go vs Push

### 1. Test 1 (`context.go`): Why did Home update? What did the console show?

`context.go("/fav")` replaces the current route, so Home is removed from the navigation stack.

When we return with `context.go("/home")`, GoRouter creates a new Home page. The console prints `Home: initState` again, and the new Home page reads the current favourite IDs from storage.

### 2. Test 2 (`context.push` / `pop`): Why is the Home heart still filled? What did the console show?

`context.push("/fav")` puts Favourites above the existing Home page; Home stays mounted underneath.

Removing the favourite updates persistent storage and the Favourites screen, but the old Home State does not automatically reload its local favourite set.

Returning with `pop()` reveals that old Home instance, so `Home: initState` is not printed a second time.

### 3. Which screen is correct, and which is stale?

Favourites is correct because it loaded the current IDs and removed the anime from its displayed list.

Home is showing an old local copy of the favourite IDs, so its filled heart is stale.

### 4. How can Test 2 be fixed with what we know? What is hard/ugly?

A simple fix is to make Favourites return a result with `Navigator.pop`, then await the result from `push` and reload favourites in Home.

Another option is to pass a callback to Favourites and call it after a change, or reload when Home becomes active.

These approaches require manually connecting the screens and remembering to refresh after every relevant change.

### 5. Would this scale to 10 screens?

Not very well. Every screen would need callbacks, return values, or its own reload logic.

As more screens share favourites, the number of connections and duplicated refresh code increases.

A shared state-management solution is designed to maintain one source of truth and notify all screens consistently.

## Screen Recording

[Watch the MyAnime Demo](https://drive.google.com/file/d/1juVcnhR0E78OvvekimPlCwmZLra_Ojqd/view?usp=drive_link)

The demo covers:

1. Turning off the internet, opening Home, and showing the error and Retry option.
2. Turning the internet back on and loading Upcoming anime to demonstrate rating and image fallbacks.
3. Searching for a phrase with no matches and showing the no-results message.
4. Signing in as account A and favouriting an anime, then signing in as account B to demonstrate separate favourites.

## Code Structure

- `api_client.dart` – shared Dio client and BaseOptions.
- `anime.dart` – null-safe model.
- `anime_service.dart` – Kitsu requests and JSON parsing.
- `api_exception.dart` – readable network/API errors.
- `auth_store.dart` – local accounts and per-user favourite IDs.
- `login_page.dart`, `home_page.dart`, `fav_page.dart` – screens.
- `anime_card.dart`, `app_drawer.dart` – reusable UI.
- `router.dart` – GoRouter routes and login redirect.