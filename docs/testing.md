# Testing and Build

## Automated Tests
The project tests were executed locally during development.

Reported result: 18 tests passed.

Run tests with:

```bash
flutter test
```

## Local APK Build

```bash
flutter pub get
flutter build apk --release
```

Output location:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## GitHub Actions

The repository includes `.github/workflows/build-apk.yml`.

The workflow runs on pushes to the main branch or through manual execution.

It:
1. Checks out the repository.
2. Sets up Java 17.
3. Sets up Flutter.
4. Installs dependencies.
5. Builds the Android release APK.
6. Uploads the APK as a workflow artifact.

The current workflow builds the APK but does not run the Flutter test suite.

## Release
The repository includes Git tags and a GitHub Release with a downloadable Android APK.

Application version: 1.0.0+1.
