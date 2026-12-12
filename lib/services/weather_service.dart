import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/weather_forecast.dart';

/// User-readable error raised when a weather request cannot be completed.
class WeatherException implements Exception {
  final String message;

  /// Creates a user-readable error raised by a weather request.
  const WeatherException(this.message);

  /// Returns the message used by the UI when reporting this failure.
  @override
  String toString() => message;
}

/// Fetches geocoded places, current forecasts, and Malawi district outlooks.
class WeatherService {
  /// Creates the API client, allowing a mock client to be injected in tests.
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Uses the device's current coordinates to fetch its forecast.
  Future<WeatherForecast> getLocalForecast() async {
    final position = await _getCurrentPosition();
    return getForecast(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  /// Searches the Open-Meteo geocoder for places matching [query].
  Future<List<WeatherPlace>> searchLocations(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.length < 2) return const [];

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': trimmedQuery,
      'count': '8',
      'language': 'en',
      'format': 'json',
    });
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw const WeatherException(
        'Could not search for that location. Please try again.',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? const [];
    return results.map((item) {
      final result = item as Map<String, dynamic>;
      return WeatherPlace(
        name: result['name'] as String,
        region: result['admin1'] as String?,
        country: result['country'] as String?,
        latitude: (result['latitude'] as num).toDouble(),
        longitude: (result['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  /// Fetches the next three days for all Malawi districts in one API request.
  Future<List<DistrictWeatherForecast>> getMalawiDistrictForecasts() async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude':
          malawiDistricts.map((district) => district.latitude).join(','),
      'longitude':
          malawiDistricts.map((district) => district.longitude).join(','),
      'daily':
          'temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '3',
    });

    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw const WeatherException(
        'Could not load Malawi district forecasts. Please try again later.',
      );
    }

    final results = jsonDecode(response.body) as List<dynamic>;
    if (results.length != malawiDistricts.length) {
      throw const WeatherException(
        'The weather service returned incomplete district forecasts.',
      );
    }

    return List<DistrictWeatherForecast>.generate(
      results.length,
      (index) {
        final result = results[index] as Map<String, dynamic>;
        final daily = result['daily'] as Map<String, dynamic>;
        return DistrictWeatherForecast(
          district: malawiDistricts[index],
          days: _parseDays(daily),
        );
      },
    );
  }

  /// Retrieves current conditions and a seven-day forecast for coordinates.
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '7',
    });

    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw const WeatherException(
        'The weather service is unavailable. Please try again later.',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final daily = data['daily'] as Map<String, dynamic>;
    return WeatherForecast(
      latitude: latitude,
      longitude: longitude,
      currentTemperature: (current['temperature_2m'] as num).toDouble(),
      currentWeatherCode: (current['weather_code'] as num).toInt(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      days: _parseDays(daily),
    );
  }

  /// Converts request connectivity failures into messages suitable for users.
  Future<http.Response> _get(Uri uri) async {
    try {
      return await _client.get(uri).timeout(const Duration(seconds: 20));
    } on http.ClientException {
      throw const WeatherException(
        'No internet connection. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const WeatherException(
        'The weather request timed out. Check your internet connection and '
        'try again.',
      );
    }
  }

  /// Converts Open-Meteo daily arrays into typed forecast-day records.
  List<WeatherDay> _parseDays(Map<String, dynamic> daily) {
    final dates = daily['time'] as List<dynamic>;
    final maxTemperatures = daily['temperature_2m_max'] as List<dynamic>;
    final minTemperatures = daily['temperature_2m_min'] as List<dynamic>;
    final rainProbabilities =
        daily['precipitation_probability_max'] as List<dynamic>;
    final codes = daily['weather_code'] as List<dynamic>?;

    return List<WeatherDay>.generate(
      dates.length,
      (index) => WeatherDay(
        date: DateTime.parse(dates[index] as String),
        minTemperature: (minTemperatures[index] as num).toDouble(),
        maxTemperature: (maxTemperatures[index] as num).toDouble(),
        rainProbability: (rainProbabilities[index] as num).round(),
        weatherCode: codes == null ? 0 : (codes[index] as num).toInt(),
      ),
    );
  }

  /// Checks location permissions and returns a fresh device position.
  Future<Position> _getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const WeatherException(
        'Turn on location services to see your local forecast.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const WeatherException(
        'Location permission is needed to show your local forecast.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const WeatherException(
        'Location access is blocked. Allow it in your device settings.',
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      throw const WeatherException(
        'Could not get your location in time. Please try again.',
      );
    }
  }
}
