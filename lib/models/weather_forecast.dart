/// A saved forecast location and its notification preference.
class WeatherLocation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final bool alertsEnabled;
  final bool isUserSaved;

  /// Creates one location that can be monitored for forecast updates.
  const WeatherLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.alertsEnabled = false,
    this.isUserSaved = true,
  });

  /// Creates an updated location while retaining all unchanged values.
  WeatherLocation copyWith({bool? alertsEnabled}) => WeatherLocation(
        id: id,
        name: name,
        latitude: latitude,
        longitude: longitude,
        alertsEnabled: alertsEnabled ?? this.alertsEnabled,
        isUserSaved: isUserSaved,
      );

  /// Serializes the location for local preferences storage.
  Map<String, Object> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'alertsEnabled': alertsEnabled,
        'isUserSaved': isUserSaved,
      };

  /// Restores a saved location, recognizing legacy auto-detected entries.
  factory WeatherLocation.fromJson(Map<String, dynamic> json) =>
      WeatherLocation(
        id: json['id'] as String,
        name: json['name'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        alertsEnabled: json['alertsEnabled'] as bool? ?? false,
        isUserSaved:
            json['isUserSaved'] as bool? ?? json['name'] != 'My location',
      );
}

/// A geocoded place that can be added to the user's monitored locations.
class WeatherPlace {
  final String name;
  final String? region;
  final String? country;
  final double latitude;
  final double longitude;

  /// Creates a geocoded place with optional region and country labels.
  const WeatherPlace({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.region,
    this.country,
  });

  /// Combines the place, region, and country into a readable location label.
  String get displayName => [
        name,
        if (region != null && region!.isNotEmpty) region,
        if (country != null && country!.isNotEmpty) country,
      ].join(', ');
}

/// Coordinates used to request the district-wide Malawi farm outlook.
class MalawiDistrict {
  final String name;
  final double latitude;
  final double longitude;

  /// Creates a district center used for a weather lookup.
  const MalawiDistrict({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

/// District centers sent together in the nationwide forecast request.
const malawiDistricts = [
  MalawiDistrict(name: 'Balaka', latitude: -14.98, longitude: 34.96),
  MalawiDistrict(name: 'Blantyre', latitude: -15.79, longitude: 35.00),
  MalawiDistrict(name: 'Chikwawa', latitude: -16.03, longitude: 34.80),
  MalawiDistrict(name: 'Chiradzulu', latitude: -15.68, longitude: 35.14),
  MalawiDistrict(name: 'Chitipa', latitude: -9.70, longitude: 33.27),
  MalawiDistrict(name: 'Dedza', latitude: -14.38, longitude: 34.33),
  MalawiDistrict(name: 'Dowa', latitude: -13.65, longitude: 33.93),
  MalawiDistrict(name: 'Karonga', latitude: -9.93, longitude: 33.93),
  MalawiDistrict(name: 'Kasungu', latitude: -13.03, longitude: 33.48),
  MalawiDistrict(name: 'Likoma', latitude: -12.06, longitude: 34.74),
  MalawiDistrict(name: 'Lilongwe', latitude: -13.98, longitude: 33.78),
  MalawiDistrict(name: 'Machinga', latitude: -14.97, longitude: 35.52),
  MalawiDistrict(name: 'Mangochi', latitude: -14.48, longitude: 35.26),
  MalawiDistrict(name: 'Mchinji', latitude: -13.80, longitude: 32.90),
  MalawiDistrict(name: 'Mulanje', latitude: -16.03, longitude: 35.50),
  MalawiDistrict(name: 'Mwanza', latitude: -15.60, longitude: 34.52),
  MalawiDistrict(name: 'Mzimba', latitude: -11.90, longitude: 33.60),
  MalawiDistrict(name: 'Neno', latitude: -15.40, longitude: 34.65),
  MalawiDistrict(name: 'Nkhata Bay', latitude: -11.61, longitude: 34.29),
  MalawiDistrict(name: 'Nkhotakota', latitude: -12.93, longitude: 34.30),
  MalawiDistrict(name: 'Nsanje', latitude: -16.92, longitude: 35.26),
  MalawiDistrict(name: 'Ntcheu', latitude: -14.82, longitude: 34.64),
  MalawiDistrict(name: 'Ntchisi', latitude: -13.37, longitude: 33.92),
  MalawiDistrict(name: 'Phalombe', latitude: -15.81, longitude: 35.65),
  MalawiDistrict(name: 'Rumphi', latitude: -11.02, longitude: 33.86),
  MalawiDistrict(name: 'Salima', latitude: -13.78, longitude: 34.46),
  MalawiDistrict(name: 'Thyolo', latitude: -16.07, longitude: 35.14),
  MalawiDistrict(name: 'Zomba', latitude: -15.39, longitude: 35.31),
];

/// A three-day forecast associated with one Malawi district.
class DistrictWeatherForecast {
  final MalawiDistrict district;
  final List<WeatherDay> days;

  /// Associates one district with its daily forecast values.
  const DistrictWeatherForecast({
    required this.district,
    required this.days,
  });
}

/// Agricultural weather values for a single forecast day.
class WeatherDay {
  final DateTime date;
  final double minTemperature;
  final double maxTemperature;
  final int rainProbability;
  final int weatherCode;

  /// Creates a daily forecast with temperature, rain, and weather-code data.
  const WeatherDay({
    required this.date,
    required this.minTemperature,
    required this.maxTemperature,
    required this.rainProbability,
    required this.weatherCode,
  });
}

/// Current conditions and daily forecast for one saved location.
class WeatherForecast {
  final double latitude;
  final double longitude;
  final double currentTemperature;
  final int currentWeatherCode;
  final int humidity;
  final double windSpeed;
  final List<WeatherDay> days;

  /// Creates current conditions and daily values for one coordinate pair.
  const WeatherForecast({
    required this.latitude,
    required this.longitude,
    required this.currentTemperature,
    required this.currentWeatherCode,
    required this.humidity,
    required this.windSpeed,
    required this.days,
  });
}

/// A concise change detected between two location forecasts.
class WeatherChange {
  final String title;
  final String message;

  /// Creates a short alert title and message for a detected change.
  const WeatherChange({required this.title, required this.message});
}

/// A locally stored weather alert shown in the notification inbox.
class WeatherNotificationRecord {
  final String locationName;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final int? notificationId;

  /// Creates a weather alert entry with its inbox read state.
  const WeatherNotificationRecord({
    required this.locationName,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.notificationId,
  });

  /// Creates an updated entry while preserving its alert details.
  WeatherNotificationRecord copyWith({bool? isRead}) =>
      WeatherNotificationRecord(
        locationName: locationName,
        title: title,
        message: message,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        notificationId: notificationId,
      );

  /// Serializes this entry for the local weather notification inbox.
  Map<String, Object?> toJson() => {
        'locationName': locationName,
        'title': title,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        'notificationId': notificationId,
      };

  /// Restores a weather alert entry from local preferences.
  factory WeatherNotificationRecord.fromJson(Map<String, dynamic> json) =>
      WeatherNotificationRecord(
        locationName: json['locationName'] as String,
        title: json['title'] as String,
        message: json['message'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        isRead: json['isRead'] as bool? ?? false,
        notificationId: json['notificationId'] as int?,
      );
}

/// A date-specific alert for likely heavy rain or crop-stressing heat.
class WeatherRiskAlert {
  final DateTime date;
  final String title;
  final String message;

  /// Creates a weather risk alert for one forecast day.
  const WeatherRiskAlert({
    required this.date,
    required this.title,
    required this.message,
  });
}

/// Finds high-rain and extreme-heat risks in the next three forecast days.
List<WeatherRiskAlert> detectWeatherRisks(WeatherForecast forecast) {
  const highRainProbability = 60;
  const extremeHeatTemperature = 35;
  final alerts = <WeatherRiskAlert>[];

  for (final day in forecast.days.take(3)) {
    final risks = <String>[];
    if (day.rainProbability >= highRainProbability) {
      risks.add(
        'Rain chance is ${day.rainProbability}%; avoid spraying before showers.',
      );
    }
    if (day.maxTemperature >= extremeHeatTemperature) {
      risks.add(
        'High heat may stress crops; water early if possible.',
      );
    }
    if (risks.isEmpty) continue;

    final hasRainRisk = day.rainProbability >= highRainProbability;
    final hasHeatRisk = day.maxTemperature >= extremeHeatTemperature;
    alerts.add(
      WeatherRiskAlert(
        date: day.date,
        title: hasRainRisk && hasHeatRisk
            ? 'High rain and heat risk'
            : hasRainRisk
                ? 'Heavy rain likely'
                : 'High heat expected',
        message: risks.join(' '),
      ),
    );
  }
  return alerts;
}

/// Returns the first notable condition, temperature, or rain change.
WeatherChange? detectWeatherChange(
  WeatherForecast previous,
  WeatherForecast next,
) {
  if (previous.currentWeatherCode != next.currentWeatherCode) {
    return WeatherChange(
      title: 'Conditions changed',
      message: 'It is now ${weatherDescription(next.currentWeatherCode)}.',
    );
  }

  if ((previous.currentTemperature - next.currentTemperature).abs() >= 3) {
    final direction = next.currentTemperature > previous.currentTemperature
        ? 'warmer'
        : 'cooler';
    return WeatherChange(
      title: 'Temperature changed',
      message: 'It is ${next.currentTemperature.round()}°C, $direction than '
          'your last update.',
    );
  }

  if (previous.days.isNotEmpty && next.days.isNotEmpty) {
    final before = previous.days.first.rainProbability;
    final after = next.days.first.rainProbability;
    if ((before < 40 && after >= 40) || (before >= 40 && after < 40)) {
      return WeatherChange(
        title: 'Rain forecast changed',
        message: 'Today’s chance of rain is now $after%.',
      );
    }
  }

  return null;
}

/// Converts a WMO weather code into a short human-readable description.
String weatherDescription(int code) => switch (code) {
      0 => 'clear skies',
      1 => 'mostly clear skies',
      2 => 'partly cloudy skies',
      3 => 'overcast skies',
      45 || 48 => 'foggy conditions',
      51 || 53 || 55 || 56 || 57 => 'drizzle',
      61 || 63 || 65 || 66 || 67 => 'rain',
      71 || 73 || 75 || 77 => 'snow',
      80 || 81 || 82 => 'rain showers',
      85 || 86 => 'snow showers',
      95 || 96 || 99 => 'thunderstorms',
      _ => 'changing conditions',
    };
