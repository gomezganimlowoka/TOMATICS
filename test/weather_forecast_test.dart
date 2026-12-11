import 'package:flutter_test/flutter_test.dart';
import 'package:tomatic/models/weather_forecast.dart';

/// Builds a minimal forecast for testing weather-change detection.
WeatherForecast _forecast({
  double temperature = 24,
  int weatherCode = 1,
  int rainProbability = 10,
}) {
  return WeatherForecast(
    latitude: -13.9,
    longitude: 33.8,
    currentTemperature: temperature,
    currentWeatherCode: weatherCode,
    humidity: 55,
    windSpeed: 8,
    days: [
      WeatherDay(
        date: DateTime(2026, 12, 9),
        minTemperature: 18,
        maxTemperature: 28,
        rainProbability: rainProbability,
        weatherCode: weatherCode,
      ),
    ],
  );
}

/// Checks forecast comparison behavior and alert thresholds.
void main() {
  test('detects a change in current conditions', () {
    final change = detectWeatherChange(
      _forecast(),
      _forecast(weatherCode: 61),
    );

    expect(change?.title, 'Conditions changed');
    expect(change?.message, 'It is now rain.');
  });

  test('alerts when the rain forecast crosses the risk threshold', () {
    final change = detectWeatherChange(
      _forecast(rainProbability: 20),
      _forecast(rainProbability: 65),
    );

    expect(change?.title, 'Rain forecast changed');
    expect(change?.message, 'Today’s chance of rain is now 65%.');
  });

  test('ignores small temperature and rain fluctuations', () {
    expect(
      detectWeatherChange(
        _forecast(),
        _forecast(temperature: 25, rainProbability: 30),
      ),
      isNull,
    );
  });
}
