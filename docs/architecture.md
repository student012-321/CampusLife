# Architecture

The project uses a layered structure to separate the user interface, data models, application logic, and platform services.

## Source Structure

### core/
Shared utilities, localization strings, themes, date formatting, and calendar utilities.

### data/
Application models, initial data, local storage, backup encoding, and semester helpers.

### logic/
Agenda generation, timetable conflict detection, status calculation, and reminder planning.

### providers/
Riverpod providers for application state.

### services/
Authentication and notification services.

### ui/
Application screens, reusable widgets, and bottom sheets.

## State Management
Flutter Riverpod is used to manage and expose application state.

## Local Persistence
AppStore uses SharedPreferences to persist application data. BackupCodec handles JSON serialization and deserialization.

## Main Dependencies
- flutter_riverpod
- shared_preferences
- file_picker
- local_auth
- crypto
- flutter_localizations

## Android Integration
The Android module includes native Kotlin integration alongside the Flutter activity and reminder-related implementation.
