import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tomatic/services/weather_service.dart';

/// Verifies the multi-district API request and parsed forecast results.
void main() {
  test('loads concise forecasts for all 28 Malawi districts in one request',
      () async {
    final service = WeatherService(
      client: MockClient((request) async {
        expect(request.url.host, 'api.open-meteo.com');
        expect(request.url.path, '/v1/forecast');
        expect(
            request.url.queryParameters['latitude']!.split(','), hasLength(28));
        expect(
          request.url.queryParameters['longitude']!.split(','),
          hasLength(28),
        );
        expect(
          request.url.queryParameters['forecast_days'],
          '3',
        );
        return http.Response(
          jsonEncode(
            List.generate(
              28,
              (_) => {
                'daily': {
                  'time': ['2026-12-11'],
                  'temperature_2m_max': [29],
                  'temperature_2m_min': [18],
                  'precipitation_probability_max': [65],
                },
              },
            ),
          ),
          200,
        );
      }),
    );

    final forecasts = await service.getMalawiDistrictForecasts();

    expect(forecasts, hasLength(28));
    expect(forecasts.first.district.name, 'Balaka');
    expect(forecasts.first.days.single.rainProbability, 65);
    expect(
      forecasts.map((forecast) => forecast.district.name),
      containsAll(['Neno', 'Zomba']),
    );
  });

  test('reports a clear error when the weather request has no connection',
      () async {
    final service = WeatherService(
      client: MockClient(
        (_) async => throw http.ClientException('Connection failed'),
      ),
    );

    await expectLater(
      service.getMalawiDistrictForecasts(),
      throwsA(
        isA<WeatherException>().having(
          (error) => error.message,
          'message',
          'No internet connection. Check your connection and try again.',
        ),
      ),
    );
  });
}
