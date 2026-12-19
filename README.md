# Sarkari Jobs

An original Flutter Android starter for discovering Indian government recruitment notices.

## Included
- Home feed, search and category filters
- Vacancy detail pages
- Official application and notification links
- Saved jobs (in-memory in this starter)
- Updates hub for admit cards, results, answer keys and exam calendar
- Profile/preferences placeholder

## Run locally
```bash
flutter create --platforms=android --org com.luckyfoundertech --project-name sarkari_jobs .
flutter pub get
flutter run
```

## Build APK
GitHub Actions builds a release APK on every push to `main` and on manual workflow dispatch. Download it from the workflow run's Artifacts section.

## Important
The bundled vacancies are clearly marked demo/sample entries, not verified live recruitment notices. Before public launch, connect trusted official recruitment sources, add an admin verification workflow, persist saved jobs/preferences, configure push notifications, and publish privacy policy/terms. Application buttons open official portals; this app does not submit government applications itself.
