# Project Structure

Tomatic is a Flutter app for offline tomato-leaf screening, local scan history,
grower accounts, and agriculture-focused weather forecasts.

## Application code

```text
lib/
  main.dart
  core/
    constants/
      app_colors.dart
      app_constants.dart
      app_text_styles.dart
    theme/
      app_theme.dart
  models/
    disease_info.dart
    prediction_result.dart
    scan_record.dart
    scan_stats.dart
    user_account.dart
    weather_forecast.dart
  repositories/
    auth_repository.dart
    scan_repository.dart
  screens/
    about_screen.dart
    guide_screen.dart
    history_screen.dart
    home_screen.dart
    landing_screen.dart
    login_screen.dart
    navigation.dart
    prediction_screen.dart
    register_screen.dart
    results_screen.dart
    splash_screen.dart
    weather_screen.dart
  services/
    image_storage_service.dart
    local_database_service.dart
    preferences_service.dart
    tflite_service.dart
    weather_notification_service.dart
    weather_service.dart
  widgets/
    app_buttons.dart
    scan_record_card.dart
    section_card.dart
    status_badge.dart
    tip_tile.dart
```

### Responsibilities and data flow

- **Core** holds app-wide constants, semantic colors, typography, and light/dark
  Material themes.
- **Models** define disease reference data, model predictions, scan records,
  user accounts, and weather/location values.
- **Services** integrate with SQLite, shared preferences, image files, the
  on-device TFLite model, Open-Meteo, and local notifications.
- **Repositories** coordinate persistence and expose app data to widgets;
  `ScanRepository` also notifies listeners when scan or preference state changes.
- **Screens** implement onboarding, authentication, scanning, results, history,
  the disease guide, settings, and weather flows.
- **Widgets** provide reusable buttons, badges, scan cards, information cards,
  and capture tips.
- **Scan flow:** `PredictionScreen` obtains an image, `TfliteService` prepares
  and classifies it, `ResultsScreen` displays the result, and
  `ScanRepository`/`LocalDatabaseService` save records and
  `ImageStorageService` keeps their images.
- **Weather flow:** `WeatherScreen` shows all Malawi district summaries until a
  place is saved, then focuses on saved places. `WeatherService` fetches the
  forecast and `WeatherNotificationService` delivers enabled alerts.

## Assets and tests

```text
assets/
  fonts/          # App typography
  images/         # Onboarding, app, and UI images
  models/         # TFLite model and matching label list
test/
  auth_test.dart
  disease_catalog_test.dart
  local_persistence_test.dart
  weather_forecast_test.dart
  weather_screen_test.dart
  weather_service_test.dart
  widget_test.dart
```

Tests cover authentication, disease lookup, local persistence, weather parsing
and display, and core navigation widgets.

## Platform and project configuration

The `android/`, `ios/`, `linux/`, `macos/`, `web/`, and `windows/` directories
contain Flutter runner and platform-specific configuration. The root
`pubspec.yaml` declares Dart/Flutter dependencies and bundled assets;
`analysis_options.yaml` configures static analysis.
