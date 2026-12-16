import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomatic/models/weather_forecast.dart';
import 'package:tomatic/screens/weather_screen.dart';
import 'package:tomatic/services/weather_notification_service.dart';
import 'package:tomatic/services/weather_service.dart';

/// Supplies deterministic forecasts so the weather screen needs no network.
class _ForecastWeatherService extends WeatherService {
  bool conditionsChanged = false;
  bool highRiskForecast = false;
  int localForecastRequests = 0;

  /// Counts local-location lookups and returns a fixed sample forecast.
  @override
  Future<WeatherForecast> getLocalForecast() async {
    localForecastRequests++;
    return WeatherForecast(
      latitude: -13.9,
      longitude: 33.8,
      currentTemperature: 24,
      currentWeatherCode: 2,
      humidity: 55,
      windSpeed: 8,
      days: [
        WeatherDay(
          date: DateTime.now(),
          minTemperature: 18,
          maxTemperature: 28,
          rainProbability: 65,
          weatherCode: 61,
        ),
      ],
    );
  }

  /// Returns a sample forecast for each configured Malawi district.
  @override
  Future<List<DistrictWeatherForecast>> getMalawiDistrictForecasts() async =>
      malawiDistricts
          .map(
            (district) => DistrictWeatherForecast(
              district: district,
              days: [
                WeatherDay(
                  date: DateTime.now(),
                  minTemperature: 18,
                  maxTemperature: 28,
                  rainProbability: 65,
                  weatherCode: 61,
                ),
              ],
            ),
          )
          .toList();

  /// Returns one fixed geocoder match for location-search tests.
  @override
  Future<List<WeatherPlace>> searchLocations(String query) async => [
        const WeatherPlace(
          name: 'Lilongwe',
          region: 'Central Region',
          country: 'Malawi',
          latitude: -13.96,
          longitude: 33.79,
        ),
      ];

  /// Returns a fixed forecast whose condition code can trigger an alert.
  @override
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
  }) async =>
      WeatherForecast(
        latitude: latitude,
        longitude: longitude,
        currentTemperature: 25,
        currentWeatherCode: conditionsChanged ? 61 : 1,
        humidity: 50,
        windSpeed: 6,
        days: List.generate(
          highRiskForecast ? 3 : 1,
          (index) => WeatherDay(
            date: DateTime.now().add(Duration(days: index)),
            minTemperature: 17,
            maxTemperature: highRiskForecast ? 36 : 27,
            rainProbability: highRiskForecast ? 70 : 20,
            weatherCode: 1,
          ),
        ),
      );
}

/// Simulates an offline weather request for the screen error state.
class _OfflineWeatherService extends WeatherService {
  @override
  Future<List<DistrictWeatherForecast>> getMalawiDistrictForecasts() async {
    throw const WeatherException(
      'No internet connection. Check your connection and try again.',
    );
  }
}

/// Records weather notifications without invoking platform plugin APIs.
class _AllowedWeatherNotifications extends WeatherNotificationService {
  final List<String> locationsAlerted = [];
  final List<WeatherChange> alertsShown = [];
  final List<int> notificationIds = [];
  final List<int> cancelledIds = [];
  int cancelAllCalls = 0;

  /// Skips plugin initialization in widget tests.
  @override
  Future<void> initialize() async {}

  /// Simulates an already-granted notification permission.
  @override
  Future<bool> requestPermission() async => true;

  /// Stores the alert location for assertions.
  @override
  Future<void> showWeatherChange(
    WeatherChange change, {
    String? locationName,
    int id = 0,
  }) async {
    locationsAlerted.add(locationName!);
    alertsShown.add(change);
    notificationIds.add(id);
  }

  /// Records a platform notification cancellation for assertions.
  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }

  /// Records a request to clear platform notifications for assertions.
  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }
}

/// Tests district fallback, saved locations, and weather alert controls.
void main() {
  testWidgets('shows a clear message when weather cannot load offline',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: WeatherScreen(
          isActive: true,
          weatherService: _OfflineWeatherService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No internet connection. Check your connection and try again.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'shows concise farm forecasts for all districts without '
      'saving a device location', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final weatherService = _ForecastWeatherService();
    await tester.pumpWidget(
      MaterialApp(
        home: WeatherScreen(
          isActive: true,
          weatherService: weatherService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Farm weather'), findsOneWidget);
    expect(find.text('Malawi district outlook'), findsOneWidget);
    expect(weatherService.localForecastRequests, 0);
    expect(malawiDistricts, hasLength(28));
    final chitipaCard = find.byKey(const ValueKey('district-outlook-Chitipa'));
    await tester.scrollUntilVisible(
      chitipaCard,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(chitipaCard, findsOneWidget);
    expect(
      find.descendant(of: chitipaCard, matching: find.textContaining('65%')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: chitipaCard,
        matching: find.textContaining('avoid spraying before showers'),
      ),
      findsOneWidget,
    );
    final nenoCard = find.byKey(const ValueKey('district-outlook-Neno'));
    await tester.scrollUntilVisible(
      nenoCard,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(nenoCard, findsOneWidget);
  });

  testWidgets(
      'shows district forecasts instead of a legacy auto-saved '
      'device location', (tester) async {
    SharedPreferences.setMockInitialValues({
      'weather_saved_locations_v1': [
        jsonEncode({
          'id': 'legacy-device-location',
          'name': 'My location',
          'latitude': -13.9,
          'longitude': 33.8,
          'alertsEnabled': false,
        }),
      ],
    });
    final weatherService = _ForecastWeatherService();
    await tester.pumpWidget(
      MaterialApp(
        home: WeatherScreen(
          isActive: true,
          weatherService: weatherService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Malawi district outlook'), findsOneWidget);
    expect(weatherService.localForecastRequests, 0);
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList('weather_saved_locations_v1'),
      isEmpty,
    );
  });

  testWidgets('saves a district forecast with independent weather alerts',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final weatherService = _ForecastWeatherService();
    weatherService.highRiskForecast = true;
    final notificationService = _AllowedWeatherNotifications();
    await tester.pumpWidget(
      MaterialApp(
        home: WeatherScreen(
          isActive: true,
          weatherService: weatherService,
          notificationService: notificationService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('weather-location-search')),
      'Lilongwe',
    );
    await tester.tap(find.byTooltip('Search locations'));
    await tester.pumpAndSettle();
    expect(find.text('Lilongwe'), findsWidgets);

    await tester.tap(find.widgetWithText(ListTile, 'Lilongwe'));
    await tester.pumpAndSettle();

    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Farm outlook'), findsOneWidget);
    expect(find.text('Rain chance'), findsNothing);
    await tester.tap(find.text('Farm outlook'));
    await tester.pumpAndSettle();
    expect(find.text('Rain chance'), findsOneWidget);
    expect(find.text('Temperature'), findsOneWidget);

    final alertSwitches = find.byType(SwitchListTile);
    expect(alertSwitches, findsOneWidget);
    await tester.ensureVisible(alertSwitches.at(0));
    await tester.tap(alertSwitches.at(0));
    await tester.pumpAndSettle();
    expect(
      notificationService.alertsShown
          .where((alert) => alert.title == 'High rain and heat risk'),
      hasLength(1),
    );
    expect(notificationService.alertsShown, hasLength(1));

    weatherService.conditionsChanged = true;
    await tester.tap(find.byTooltip('Refresh forecast'));
    await tester.pumpAndSettle();
    expect(
      notificationService.locationsAlerted,
      contains('Lilongwe, Central Region, Malawi'),
    );
    expect(
      notificationService.alertsShown
          .where((alert) => alert.title == 'High rain and heat risk'),
      hasLength(1),
    );
    expect(notificationService.alertsShown, hasLength(2));

    final persisted = await SharedPreferences.getInstance();
    final locations = persisted.getStringList('weather_saved_locations_v1')!;
    expect(locations, hasLength(1));
    expect(
      locations.map((item) =>
          (jsonDecode(item) as Map<String, dynamic>)['alertsEnabled']),
      everyElement(isTrue),
    );
    expect(
      persisted.getStringList('weather_notified_risks_v1'),
      hasLength(1),
    );

    await tester.tap(find.byTooltip('Weather notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Weather notifications'), findsOneWidget);
    expect(find.text('High rain and heat risk'), findsOneWidget);
    expect(find.text('Conditions changed'), findsOneWidget);
    final notificationHistory =
        persisted.getStringList('weather_notification_history_v1')!;
    expect(
      notificationHistory.map(
        (item) => (jsonDecode(item) as Map<String, dynamic>)['isRead'],
      ),
      everyElement(isTrue),
    );

    final deletedEntry = WeatherNotificationRecord.fromJson(
      jsonDecode(notificationHistory.first) as Map<String, dynamic>,
    );
    await tester.tap(find.byTooltip('Delete notification').first);
    await tester.pumpAndSettle();
    expect(notificationService.cancelledIds, [deletedEntry.notificationId]);
    expect(find.text('Conditions changed'), findsNothing);
    expect(find.text('High rain and heat risk'), findsOneWidget);

    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('No weather notifications yet.'), findsOneWidget);
    expect(notificationService.cancelAllCalls, 1);
    expect(
      persisted.getStringList('weather_notification_history_v1'),
      isEmpty,
    );
  });
}
