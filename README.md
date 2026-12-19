# Sarkari Jobs

Flutter Android app for discovering recruitment links published on official Indian recruiting-body websites.

## Live official-source feed
A scheduled GitHub Actions crawler scans an allow-list of recruiting portals every six hours and publishes `data/jobs.json`. The crawler covers SSC, UPSC, Railway Recruitment Boards, IBPS, SBI, RBI, Chhattisgarh PSC, Chhattisgarh Vyapam, Employment News, National Career Service, NABARD, SEBI, UPSSSC, TNPSC, BPSC and UPPSC.

Only links found on the allow-listed recruiting body's own domain are indexed. The crawler does not invent eligibility, age limits, fees, salary, vacancy counts or deadlines. These fields remain marked for verification until available from a specific official notice. A link being listed does not guarantee that applications remain open; check the original notification.

## Android debug APK
GitHub Actions builds a debug APK on each push and manual dispatch. Download `sarkari-jobs-debug-apk` from the successful run's Artifacts section.

## Run locally
```bash
flutter create --platforms=android --org com.luckyfoundertech --project-name sarkari_jobs .
flutter pub get
flutter run
```

## Disclaimer
Independent information app; not affiliated with any government department. Apply buttons open official portals; the app does not submit applications. Always verify the linked notification before applying.
