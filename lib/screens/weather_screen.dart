import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/weather_forecast.dart';
import '../services/weather_notification_service.dart';
import '../services/weather_service.dart';

/// Displays saved-location forecasts or the nationwide Malawi farm outlook.
class WeatherScreen extends StatefulWidget {
  final bool isActive;
  final WeatherService? weatherService;
  final WeatherNotificationService? notificationService;

  /// Creates the weather tab with optional service implementations for tests.
  const WeatherScreen({
    super.key,
    required this.isActive,
    this.weatherService,
    this.notificationService,
  });

  /// Creates state for saved locations, forecast data, and refreshes.
  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

/// Loads forecasts, persists monitored places, and manages weather alerts.
class _WeatherScreenState extends State<WeatherScreen>
    with WidgetsBindingObserver {
  static const _locationsPreferenceKey = 'weather_saved_locations_v1';
  static const _notifiedRiskKeysPreferenceKey = 'weather_notified_risks_v1';
  static const _notificationHistoryPreferenceKey =
      'weather_notification_history_v1';
  static const _refreshInterval = Duration(minutes: 45);

  late final WeatherService _weatherService =
      widget.weatherService ?? WeatherService();
  late final WeatherNotificationService _notificationService =
      widget.notificationService ?? WeatherNotificationService();

  final List<WeatherLocation> _locations = [];
  final Map<String, WeatherForecast> _forecasts = {};
  final Map<String, WeatherForecast> _previousForecasts = {};
  final Set<String> _notifiedRiskKeys = {};
  final List<WeatherNotificationRecord> _notificationHistory = [];
  List<DistrictWeatherForecast> _districtForecasts = [];
  Timer? _refreshTimer;
  DateTime? _lastUpdated;
  String? _errorMessage;
  String? _selectedLocationId;
  List<WeatherPlace> _searchResults = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  bool _isSearching = false;
  bool _isAddingLocation = false;
  bool _hasInitialized = false;

  /// Starts lifecycle observation and initializes weather when this tab opens.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isActive) _initialize();
  }

  /// Initializes the screen when navigation activates it after construction.
  @override
  void didUpdateWidget(covariant WeatherScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive && !_hasInitialized) {
      _initialize();
    }
  }

  /// Refreshes stale forecasts when the app returns to the foreground.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.isActive &&
        (_lastUpdated == null ||
            DateTime.now().difference(_lastUpdated!) >= _refreshInterval)) {
      _refresh();
    }
  }

  /// Cancels timers and releases observers and controllers.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Restores saved places or loads all district forecasts on first use.
  Future<void> _initialize() async {
    _hasInitialized = true;
    final preferences = await SharedPreferences.getInstance();
    _notifiedRiskKeys.addAll(
        preferences.getStringList(_notifiedRiskKeysPreferenceKey) ?? []);
    _notificationHistory
      ..clear()
      ..addAll(
        (preferences.getStringList(_notificationHistoryPreferenceKey) ?? [])
            .map(
          (item) => WeatherNotificationRecord.fromJson(
            jsonDecode(item) as Map<String, dynamic>,
          ),
        ),
      );
    final storedLocations =
        preferences.getStringList(_locationsPreferenceKey) ?? const [];
    final decodedLocations = storedLocations
        .map((item) => WeatherLocation.fromJson(
              jsonDecode(item) as Map<String, dynamic>,
            ))
        .toList();
    final locations =
        decodedLocations.where((location) => location.isUserSaved).toList();
    if (locations.length != decodedLocations.length) {
      await preferences.setStringList(
        _locationsPreferenceKey,
        locations.map((location) => jsonEncode(location.toJson())).toList(),
      );
    }
    if (!mounted) return;

    if (locations.isNotEmpty) {
      setState(() {
        _locations
          ..clear()
          ..addAll(locations);
        _selectedLocationId = locations.first.id;
      });
      if (locations.any((location) => location.alertsEnabled)) {
        await _notificationService.initialize();
      }
      await _refreshAll();
      return;
    }

    await _refreshDistricts();
  }

  /// Saves the current monitored locations in shared preferences.
  Future<void> _persistLocations() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _locationsPreferenceKey,
      _locations.map((location) => jsonEncode(location.toJson())).toList(),
    );
  }

  /// Requests permission when needed and updates alerts for one location.
  Future<void> _setLocationAlerts(
    WeatherLocation location,
    bool enabled, {
    bool requestPermission = true,
  }) async {
    if (enabled && requestPermission) {
      final granted = await _notificationService.requestPermission();
      if (!mounted) return;
      if (!granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Allow notifications to receive weather alerts.'),
          ),
        );
        return;
      }
    }

    final index = _locations.indexWhere((item) => item.id == location.id);
    if (index == -1) return;
    final updatedLocation = location.copyWith(alertsEnabled: enabled);
    setState(() {
      _locations[index] = updatedLocation;
    });
    await _persistLocations();
    if (enabled) {
      final forecast = _forecasts[location.id];
      if (forecast != null) {
        await _showWeatherRiskAlerts(updatedLocation, forecast);
      }
    }
  }

  /// Sends each forecast risk once per saved location and calendar date.
  Future<void> _showWeatherRiskAlerts(
    WeatherLocation location,
    WeatherForecast forecast,
  ) async {
    if (!location.alertsEnabled) return;

    final risks = detectWeatherRisks(forecast);
    if (risks.isEmpty) return;

    final today = DateTime.now();
    final dateKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    final riskKey = '${location.id}:$dateKey:daily-risk';
    if (_notifiedRiskKeys.contains(riskKey)) return;

    final titles = risks.map((risk) => risk.title).toSet();
    final message = risks
        .map(
          (risk) => '${DateFormat.E().format(risk.date)}: ${risk.message}',
        )
        .join(' ');
    await _sendWeatherNotification(
      WeatherChange(
        title: titles.length == 1 ? titles.single : 'Weather risks ahead',
        message: message,
      ),
      locationName: location.name,
      id: _notificationId(riskKey),
    );
    _notifiedRiskKeys.add(riskKey);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _notifiedRiskKeysPreferenceKey,
      _notifiedRiskKeys.toList(),
    );
  }

  /// Delivers an alert and adds it to the persistent in-app notification list.
  Future<void> _sendWeatherNotification(
    WeatherChange change, {
    required String locationName,
    required int id,
  }) async {
    await _notificationService.showWeatherChange(
      change,
      locationName: locationName,
      id: id,
    );
    _notificationHistory.insert(
      0,
      WeatherNotificationRecord(
        locationName: locationName,
        title: change.title,
        message: change.message,
        createdAt: DateTime.now(),
        notificationId: id,
      ),
    );
    if (mounted) setState(() {});
    await _persistNotificationHistory();
  }

  /// Persists notification inbox entries after reads or deletions.
  Future<void> _persistNotificationHistory() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _notificationHistoryPreferenceKey,
      _notificationHistory.map((entry) => jsonEncode(entry.toJson())).toList(),
    );
  }

  /// Removes an alert from the inbox and the platform tray.
  Future<void> _deleteWeatherNotification(
    WeatherNotificationRecord entry,
  ) async {
    final notificationId = entry.notificationId;
    if (notificationId != null) {
      await _notificationService.cancel(notificationId);
    }
    if (!mounted) return;
    setState(() => _notificationHistory.remove(entry));
    await _persistNotificationHistory();
  }

  /// Clears all weather alerts from the inbox and platform notification tray.
  Future<void> _clearWeatherNotifications() async {
    await _notificationService.cancelAll();
    if (!mounted) return;
    setState(_notificationHistory.clear);
    await _persistNotificationHistory();
  }

  /// Marks inbox alerts as read and opens the weather notification sheet.
  Future<void> _openWeatherNotifications() async {
    if (_notificationHistory.any((entry) => !entry.isRead)) {
      setState(() {
        for (var index = 0; index < _notificationHistory.length; index++) {
          _notificationHistory[index] =
              _notificationHistory[index].copyWith(isRead: true);
        }
      });
      await _persistNotificationHistory();
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 12, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Weather notifications',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        if (_notificationHistory.isNotEmpty)
                          TextButton.icon(
                            onPressed: () async {
                              await _clearWeatherNotifications();
                              if (context.mounted) setSheetState(() {});
                            },
                            icon: const Icon(Icons.delete_sweep_outlined),
                            label: const Text('Clear all'),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _notificationHistory.isEmpty
                        ? Center(
                            child: Text(
                              'No weather notifications yet.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _notificationHistory.length,
                            itemBuilder: (context, index) {
                              final entry = _notificationHistory[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: Image.asset(
                                    'assets/images/happy.png',
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.contain,
                                    semanticLabel: 'Tomatic',
                                  ),
                                  title: Text(
                                    entry.title,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  trailing: IconButton(
                                    tooltip: 'Delete notification',
                                    onPressed: () async {
                                      await _deleteWeatherNotification(entry);
                                      if (context.mounted) {
                                        setSheetState(() {});
                                      }
                                    },
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.message,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${entry.locationName} · '
                                          '${DateFormat.yMMMd().add_jm().format(entry.createdAt)}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Creates a stable positive notification identifier from a key.
  int _notificationId(String key) => key.codeUnits.fold<int>(
        17,
        (hash, unit) => (hash * 31 + unit) & 0x7fffffff,
      );

  /// Gets a device-location forecast and saves it as the monitored place.
  Future<void> _refreshLocal() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final forecast = await _weatherService.getLocalForecast();
      if (!mounted) return;
      final location = WeatherLocation(
        id: _locationId(forecast.latitude, forecast.longitude),
        name: 'My location',
        latitude: forecast.latitude,
        longitude: forecast.longitude,
      );
      setState(() {
        _locations
          ..clear()
          ..add(location);
        _selectedLocationId = location.id;
        _forecasts[location.id] = forecast;
        _previousForecasts[location.id] = forecast;
        _lastUpdated = DateTime.now();
      });
      await _persistLocations();
      _scheduleRefresh();
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Loads a brief forecast for every Malawi district.
  Future<void> _refreshDistricts() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final forecasts = await _weatherService.getMalawiDistrictForecasts();
      if (!mounted) return;
      setState(() {
        _districtForecasts = forecasts;
        _lastUpdated = DateTime.now();
      });
      _scheduleRefresh();
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Refreshes all saved places, or districts when no place is saved.
  Future<void> _refreshAll() async {
    if (_isLoading) return;
    if (_locations.isEmpty) {
      await _refreshDistricts();
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    var succeeded = false;
    for (final location in List<WeatherLocation>.of(_locations)) {
      try {
        final forecast = await _weatherService.getForecast(
          latitude: location.latitude,
          longitude: location.longitude,
        );
        if (!mounted) return;
        final previous = _previousForecasts[location.id];
        final change =
            previous == null ? null : detectWeatherChange(previous, forecast);
        setState(() {
          _forecasts[location.id] = forecast;
          _previousForecasts[location.id] = forecast;
          _lastUpdated = DateTime.now();
        });
        succeeded = true;
        if (change != null && location.alertsEnabled) {
          await _sendWeatherNotification(
            change,
            locationName: location.name,
            id: _notificationId('${location.id}:forecast-change'),
          );
        }
        await _showWeatherRiskAlerts(location, forecast);
      } on Exception catch (error) {
        if (mounted) setState(() => _errorMessage = error.toString());
      }
    }
    if (succeeded) _scheduleRefresh();
    if (mounted) setState(() => _isLoading = false);
  }

  /// Schedules another forecast update after the configured interval.
  void _scheduleRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(_refreshInterval, _refreshAll);
  }

  /// Looks up places matching the current search text.
  Future<void> _searchLocations() async {
    final query = _searchController.text.trim();
    if (query.length < 2) {
      setState(() {
        _searchResults = [];
        _errorMessage = 'Enter at least two characters to search.';
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchResults = [];
      _errorMessage = null;
    });
    try {
      final results = await _weatherService.searchLocations(query);
      if (mounted) setState(() => _searchResults = results);
      if (mounted && results.isEmpty) {
        setState(() => _errorMessage = 'No matching locations found.');
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  /// Fetches, selects, and persists a newly monitored place.
  Future<void> _addLocation(WeatherPlace place) async {
    setState(() {
      _isAddingLocation = true;
      _errorMessage = null;
    });
    try {
      final id = _locationId(place.latitude, place.longitude);
      final existing = _locations.where((location) => location.id == id);
      if (existing.isNotEmpty) {
        setState(() {
          _selectedLocationId = id;
          _searchResults = [];
          _searchController.clear();
        });
        return;
      }

      final forecast = await _weatherService.getForecast(
        latitude: place.latitude,
        longitude: place.longitude,
      );
      if (!mounted) return;
      final location = WeatherLocation(
        id: id,
        name: place.displayName,
        latitude: place.latitude,
        longitude: place.longitude,
      );
      setState(() {
        _locations.add(location);
        _selectedLocationId = id;
        _forecasts[id] = forecast;
        _previousForecasts[id] = forecast;
        _searchResults = [];
        _searchController.clear();
        _lastUpdated = DateTime.now();
      });
      await _persistLocations();
      _scheduleRefresh();
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isAddingLocation = false);
    }
  }

  /// Removes a saved place and restores the district overview if none remain.
  Future<void> _removeLocation(WeatherLocation location) async {
    setState(() {
      _locations.removeWhere((item) => item.id == location.id);
      _forecasts.remove(location.id);
      _previousForecasts.remove(location.id);
      if (_selectedLocationId == location.id) {
        _selectedLocationId = _locations.isEmpty ? null : _locations.first.id;
      }
    });
    await _persistLocations();
    if (_locations.isEmpty && widget.isActive) await _refreshDistricts();
  }

  /// Builds a stable local key from a location's rounded coordinates.
  String _locationId(double latitude, double longitude) =>
      '${latitude.toStringAsFixed(4)}_${longitude.toStringAsFixed(4)}';

  /// Delegates refresh to the saved-place or district forecast flow.
  Future<void> _refresh() async {
    await _refreshAll();
  }

  /// Builds search, location management, and concise farming summaries.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farm weather'),
        actions: [
          IconButton(
            tooltip: 'Weather notifications',
            onPressed: _openWeatherNotifications,
            icon: Badge(
              isLabelVisible:
                  _notificationHistory.any((entry) => !entry.isRead),
              label: Text(
                '${_notificationHistory.where((entry) => !entry.isRead).length}',
              ),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Refresh forecast',
            onPressed: _isLoading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          if (_locations.isEmpty)
            IconButton(
              tooltip: 'Use my location',
              onPressed: _isLoading ? null : _refreshLocal,
              icon: const Icon(Icons.my_location_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceSm,
            AppConstants.spaceLg,
            AppConstants.spaceXl,
          ),
          children: [
            Text(
              'Weather for farmers',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppConstants.spaceXs),
            Text(
              'Brief rain and temperature outlooks to help plan farm work.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('weather-location-search'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchLocations(),
                    decoration: const InputDecoration(
                      labelText: 'Save a town or district to monitor',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.spaceSm),
                IconButton.filled(
                  tooltip: 'Search locations',
                  onPressed: _isSearching ? null : _searchLocations,
                  icon: _isSearching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search_rounded),
                ),
              ],
            ),
            if (_isAddingLocation) ...[
              const SizedBox(height: AppConstants.spaceSm),
              const LinearProgressIndicator(),
            ],
            if (_searchResults.isNotEmpty) ...[
              const SizedBox(height: AppConstants.spaceSm),
              Card(
                child: Column(
                  children: _searchResults
                      .map(
                        (place) => ListTile(
                          leading: const Icon(Icons.location_on_outlined),
                          title: Text(place.name),
                          subtitle: Text(
                            [
                              if (place.region != null) place.region!,
                              if (place.country != null) place.country!,
                            ].join(', '),
                          ),
                          trailing: const Icon(Icons.add_circle_outline),
                          onTap: _isAddingLocation
                              ? null
                              : () => _addLocation(place),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: AppConstants.spaceSm),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: AppConstants.spaceMd),
            if (_locations.isEmpty) ...[
              Text('Malawi district outlook',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: AppConstants.spaceXs),
              Text(
                'Next 3 days · highest rain chance and farm action for each '
                'district.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _refreshLocal,
                icon: const Icon(Icons.my_location_rounded),
                label: const Text('Monitor my location instead'),
              ),
              const SizedBox(height: AppConstants.spaceXxl),
              if (_districtForecasts.isEmpty && _isLoading)
                const _WeatherLoadingCard()
              else
                ..._districtForecasts.map(
                  (districtForecast) => _AgricultureSummaryCard(
                    key: ValueKey(
                      'district-outlook-${districtForecast.district.name}',
                    ),
                    title: districtForecast.district.name,
                    days: districtForecast.days,
                  ),
                ),
            ] else ...[
              Text('Saved locations', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppConstants.spaceSm),
              ..._locations.map(
                (location) {
                  final forecast = _forecasts[location.id];
                  return Card(
                    key: ValueKey('saved-location-${location.id}'),
                    margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                    child: Column(
                      children: [
                        ListTile(
                          selected: location.id == _selectedLocationId,
                          leading: Icon(
                            location.name == 'My location'
                                ? Icons.my_location_rounded
                                : Icons.location_on_outlined,
                            color: scheme.primary,
                          ),
                          title: Text(location.name),
                          onTap: () => setState(
                            () => _selectedLocationId = location.id,
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove ${location.name}',
                            onPressed: () => _removeLocation(location),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          title: const Text('Weather alerts'),
                          subtitle: const Text('Notify about notable changes'),
                          value: location.alertsEnabled,
                          onChanged: (enabled) =>
                              _setLocationAlerts(location, enabled),
                        ),
                        ExpansionTile(
                          key: PageStorageKey('outlook-${location.id}'),
                          title: const Text('Farm outlook'),
                          subtitle: const Text(
                            'Show rain, temperature and farm advice',
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: forecast != null
                                  ? _AgricultureSummaryContent(
                                      days: forecast.days,
                                    )
                                  : _isLoading
                                      ? const _WeatherLoadingCard()
                                      : const Text('Forecast unavailable.'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            if (_lastUpdated != null) ...[
              const SizedBox(height: AppConstants.spaceMd),
              Text(
                'Updated ${DateFormat.jm().format(_lastUpdated!)}'
                '${_isLoading ? ' · refreshing' : ''}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading indicator shown while district or location forecasts are fetched.
class _WeatherLoadingCard extends StatelessWidget {
  const _WeatherLoadingCard();

  /// Builds the weather loading message.
  @override
  Widget build(BuildContext context) => const Card(
        child: Padding(
          padding: EdgeInsets.all(AppConstants.spaceLg),
          child: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: AppConstants.spaceMd),
              Expanded(child: Text('Loading farming outlooks for Malawi…')),
            ],
          ),
        ),
      );
}

/// Summarizes rain likelihood, temperature, and an actionable farm note.
class _AgricultureSummaryCard extends StatelessWidget {
  final String title;
  final List<WeatherDay> days;

  /// Creates a three-day farm summary for a place or district.
  const _AgricultureSummaryCard({
    super.key,
    required this.title,
    required this.days,
  });

  /// Builds the summary card or an unavailable-forecast message.
  @override
  Widget build(BuildContext context) {
    final outlook = days.take(3).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: _AgricultureSummaryContent(
          title: title,
          days: outlook,
        ),
      ),
    );
  }
}

/// Displays rain likelihood, temperature, and a farm action inside its parent.
class _AgricultureSummaryContent extends StatelessWidget {
  final String? title;
  final List<WeatherDay> days;

  const _AgricultureSummaryContent({
    this.title,
    required this.days,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final outlook = days.take(3).toList();

    if (outlook.isEmpty) {
      return Text(
        title == null
            ? 'Forecast unavailable.'
            : '$title: forecast unavailable.',
      );
    }

    return _buildOutlook(context, outlook, theme, scheme);
  }

  /// Selects the three-day rain and temperature extremes for display.
  Widget _buildOutlook(
    BuildContext context,
    List<WeatherDay> days,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final wettestDay = days.reduce(
      (a, b) => a.rainProbability >= b.rainProbability ? a : b,
    );
    final coldestDay = days.reduce(
      (a, b) => a.minTemperature <= b.minTemperature ? a : b,
    );
    final hottestDay = days.reduce(
      (a, b) => a.maxTemperature >= b.maxTemperature ? a : b,
    );
    final minimum = coldestDay.minTemperature.round();
    final maximum = hottestDay.maxTemperature.round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(title!, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceSm),
        ],
        Row(
          children: [
            Expanded(
              child: _OutlookMetric(
                label: 'Rain chance',
                value: '${wettestDay.rainProbability}% · '
                    '${DateFormat.E().format(wettestDay.date)}',
                icon: Icons.water_drop_outlined,
              ),
            ),
            Expanded(
              child: _OutlookMetric(
                label: 'Temperature',
                value: '$minimum–$maximum°C',
                icon: Icons.thermostat_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm),
        Text(
          _farmAdvice(wettestDay, maximum),
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Displays one labeled metric in an agriculture summary.
class _OutlookMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  /// Creates a metric with its label, value, and visual icon.
  const _OutlookMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  /// Builds the icon and text for a forecast metric.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: AppConstants.spaceXs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall),
              Text(value, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Recommends a field action based on rain probability and forecast heat.
String _farmAdvice(WeatherDay wettestDay, int maximumTemperature) {
  final day = DateFormat.E().format(wettestDay.date);
  final rainAdvice = switch (wettestDay.rainProbability) {
    >= 60 => 'Rain is likely on $day; avoid spraying before showers.',
    >= 30 => 'Rain is possible on $day; check conditions before planting '
        'or spraying.',
    _ => 'Low rain chance; check soil moisture before planting or applying '
        'inputs.',
  };
  if (maximumTemperature >= 35) {
    return '$rainAdvice High heat may stress crops; water early if possible.';
  }
  return rainAdvice;
}
