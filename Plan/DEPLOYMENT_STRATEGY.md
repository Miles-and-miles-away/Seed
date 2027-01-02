# Deployment Strategy

Firebase deployment reference shared by both store tracks. The Play
Console track is `PLAY_STORE_DEPLOYMENT.md`, the App Store track is
`APP_STORE_DEPLOYMENT.md`, and the release build commands live in the
`Makefile` (`make release-android`, `make release-ios`). Nothing about
the stores is restated here.

---

## Table of Contents

1. [Firebase Environments](#firebase-environments)
2. [Deploy Commands](#deploy-commands)
3. [Legal Pages (Firebase Hosting)](#legal-pages-firebase-hosting)
4. [Firebase Emulator Suite](#firebase-emulator-suite)

---

## Firebase Environments

Project aliases are configured in `.firebaserc`:

| Alias     | Project ID   | Purpose                    |
|-----------|--------------|----------------------------|
| `dev`     | `seed-dev`   | Development & alpha testing |
| `prod`    | `seed-3d48d` | Production                 |

Use `--project <alias>` with any Firebase CLI command to target the right environment.

> `seed-dev` has not been created; only `seed-3d48d` exists in the
> account. Every `--project dev` command fails until it is. Creating it
> means duplicating from prod: Auth providers, Firestore rules and
> indexes, Cloud Functions, the seeded read-only collections, FCM, and
> `flutterfire configure --project=seed-dev --out=lib/firebase_options_dev.dart`.

---

## Deploy Commands

```bash
# Deploy everything to dev
npm run firebase -- deploy --project dev

# Deploy everything to prod
npm run firebase -- deploy --project prod

# Deploy specific services
npm run firebase -- deploy --only firestore:rules --project dev
npm run firebase -- deploy --only functions --project prod
npm run firebase -- deploy --only firestore:indexes --project dev
```

Deploy the functions before an app release that adds a user field.
`syncOfflineLogs` refuses a batch with a user field that it does not
know, so an older function blocks the waiting logs of the new app.

---

## Legal Pages (Firebase Hosting)

The privacy policy, terms of service and account-deletion page are
served from Firebase Hosting on the prod project. Both store listings
point at these URLs, and Google Play requires the deletion URL.

| Page | URL |
|------|-----|
| Privacy policy | https://seedahabit.com/privacy |
| Terms of service | https://seedahabit.com/terms |
| Account deletion | https://seedahabit.com/delete-account |
| Tester sign-up | https://seedahabit.com/beta |

`/beta` is not a legal page: it walks Android closed-track and iPhone
TestFlight testers through joining. Its text and the Google Group,
opt-in, store and TestFlight links live in the same generator script,
so edit them there, not in `public/`. Its screenshot composite is
hand-placed: `public/images/seed-preview.webp` for the page and a JPEG
copy, `seed-preview.jpg`, for link previews.

The legal HTML in `public/` is generated from the in-app text in
`legal_content.dart`, so the app and the hosted legal pages never
diverge.

The home page comes from the same generator. Its layout is
`scripts/site/home.html` and its text in three languages is
`scripts/site/home_text.json`. The generator also cuts the app font
in `assets/fonts` to the glyphs the pages use, into `public/fonts`.
Edit the stylesheets and the scripts in place: `public/site.css` is the
theme that every page shares, `public/home.css` styles the home page,
and `public/page.css` styles the legal pages and `/beta`.

`public/mascots.js` draws the mascots on a canvas. It is a port of the
Dart painters in `lib/features/mascot/presentation/drawn`, so a change
to a painter needs the same change in this file. `public/home.js`
animates the mascots.

After editing any of these sources, rebuild in the `seed` conda env
(the font step needs `fonttools` and `brotli`) and redeploy:

```bash
conda activate seed
python scripts/site/build_site.py
npm run firebase -- deploy --only hosting --project prod
```

Preview locally with `npm run firebase -- emulators:start --only hosting`.
Plain static servers do not honour the `cleanUrls` setting in
`firebase.json`, so `/privacy` returns 404 on them.

---

## Firebase Emulator Suite

Local development uses the Firebase Emulator Suite to avoid hitting
cloud projects. Emulator ports are configured in `firebase.json`:

| Service    | Port |
|------------|------|
| Auth       | 9099 |
| Firestore  | 8080 |
| Emulator UI| 4000 |

### Starting the emulators

```bash
npm run firebase -- emulators:start
```

The Emulator UI is available at `http://localhost:4000`.

### Running the app with emulators

```bash
flutter run --dart-define=USE_EMULATOR=true
```

This connects Auth and Firestore to the local emulators (`main.dart`
checks the `USE_EMULATOR` flag). The host is `10.0.2.2` on Android
emulators and `localhost` elsewhere; for a physical device, use the
machine's LAN IP.

### Emulator host by device type

| Device            | Host        |
|-------------------|-------------|
| Android emulator  | `10.0.2.2`  |
| iOS simulator     | `localhost`  |
| Physical device   | Machine's LAN IP |
