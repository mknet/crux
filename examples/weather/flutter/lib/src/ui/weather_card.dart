import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/types.dart';

enum WeatherType {
  thunderstorm,
  drizzle,
  rain,
  snow,
  atmosphere,
  clearDay,
  clearNight,
  clouds,
  unknown,
}

WeatherType weatherTypeForCode(int code, bool isDay) {
  if (code >= 200 && code <= 232) return WeatherType.thunderstorm;
  if (code >= 300 && code <= 321) return WeatherType.drizzle;
  if (code >= 500 && code <= 531) return WeatherType.rain;
  if (code >= 600 && code <= 622) return WeatherType.snow;
  if (code >= 701 && code <= 781) return WeatherType.atmosphere;
  if (code == 800) return isDay ? WeatherType.clearDay : WeatherType.clearNight;
  if (code >= 801 && code <= 804) return WeatherType.clouds;
  return WeatherType.unknown;
}

IconData iconForWeatherType(WeatherType type) {
  return switch (type) {
    WeatherType.thunderstorm => Icons.thunderstorm_outlined,
    WeatherType.drizzle => Icons.grain_outlined,
    WeatherType.rain => Icons.umbrella_outlined,
    WeatherType.snow => Icons.ac_unit_outlined,
    WeatherType.atmosphere => Icons.visibility_outlined,
    WeatherType.clearDay => Icons.wb_sunny_outlined,
    WeatherType.clearNight => Icons.nights_stay_outlined,
    WeatherType.clouds => Icons.cloud_outlined,
    WeatherType.unknown => Icons.wb_sunny_outlined,
  };
}

class WeatherCard extends StatelessWidget {
  final CurrentWeatherResponse data;

  const WeatherCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weather = data.weather.isNotEmpty ? data.weather.first : null;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final isDay = now >= data.sys.sunrise && now <= data.sys.sunset;
    final wType = weather != null
        ? weatherTypeForCode(weather.id, isDay)
        : WeatherType.unknown;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              data.name,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Icon(iconForWeatherType(wType),
                size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${data.main.temp.toStringAsFixed(1)}°',
                  style: theme.textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (weather != null)
                      Text(weather.main,
                          style: theme.textTheme.titleMedium),
                    if (weather != null)
                      Text(
                        _capitalize(weather.description),
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _minMaxTemp(context, Icons.arrow_downward,
                    '${data.main.tempMin.toStringAsFixed(1)}°'),
                const SizedBox(width: 16),
                _minMaxTemp(context, Icons.arrow_upward,
                    '${data.main.tempMax.toStringAsFixed(1)}°'),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 16,
              children: [
                _detail(context, Icons.thermostat_outlined, 'Feels Like',
                    '${data.main.feelsLike.toStringAsFixed(1)}°'),
                _detail(context, Icons.water_drop_outlined, 'Humidity',
                    '${data.main.humidity}%'),
                _detail(context, Icons.air_outlined, 'Wind',
                    '${data.wind.speed.toStringAsFixed(1)} m/s'),
                _detail(context, Icons.speed_outlined, 'Pressure',
                    '${data.main.pressure} hPa'),
                _detail(context, Icons.cloud_outlined, 'Clouds',
                    '${data.clouds.all}%'),
                _detail(context, Icons.visibility_outlined, 'Visibility',
                    '${data.visibility ~/ 1000} km'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _sunTime(context, Icons.wb_sunny_outlined, 'Sunrise',
                    _formatTime(data.sys.sunrise)),
                const SizedBox(width: 24),
                _sunTime(context, Icons.nights_stay_outlined, 'Sunset',
                    _formatTime(data.sys.sunset)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _minMaxTemp(BuildContext ctx, IconData icon, String text) {
    final color = Theme.of(ctx).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 4),
        Text(text,
            style: Theme.of(ctx)
                .textTheme
                .bodyMedium
                ?.copyWith(color: color)),
      ],
    );
  }

  Widget _detail(
      BuildContext ctx, IconData icon, String title, String value) {
    final theme = Theme.of(ctx);
    return SizedBox(
      width: 140,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.labelMedium),
                    Text(value,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sunTime(
      BuildContext ctx, IconData icon, String label, String time) {
    final theme = Theme.of(ctx);
    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: 4),
        Text(time, style: theme.textTheme.bodyMedium),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }

  String _formatTime(int epochSeconds) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000);
    return DateFormat.Hm().format(dt);
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}
