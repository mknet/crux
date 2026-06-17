import 'package:flutter/foundation.dart';

import 'package:weather_flutter/src/rust/api/core.dart';

import 'bincode.dart';
import 'http_client.dart';
import 'key_value_store.dart';
import 'location_manager.dart';
import 'types.dart';

/// Central bridge between the Flutter shell and the Rust core.
///
/// Mirrors the role of `Core.kt` in the Android shell:
///   1. Sends events to the core via [update].
///   2. Processes the returned effects.
///   3. Resolves effects by calling back into the core.
///   4. Emits new [ViewModel]s through [viewModel].
class Core extends ChangeNotifier {
  final CruxCore _core;
  final CruxHttpClient _http;
  final CruxKeyValueStore _kv;
  final CruxLocationManager _location;

  ViewModel _viewModel;
  ViewModel get viewModel => _viewModel;

  Core({
    CruxHttpClient? http,
    CruxKeyValueStore? kv,
    CruxLocationManager? location,
  })  : _core = CruxCore(),
        _http = http ?? CruxHttpClient(),
        _kv = kv ?? CruxKeyValueStore(),
        _location = location ?? CruxLocationManager(),
        _viewModel = _initialViewModel();

  /// Send an [Event] to the Rust core and process all resulting effects.
  Future<void> update(Event event) async {
    final effectsBytes = await _core.update(data: event.toBytes());
    await _handleEffects(effectsBytes);
  }

  Future<void> _handleEffects(Uint8List effectsBytes) async {
    final requests = deserializeRequests(effectsBytes);
    for (final request in requests) {
      await _processRequest(request);
    }
  }

  Future<void> _processRequest(Request request) async {
    switch (request.effect) {
      case EffectRender():
        await _render();

      case EffectHttp(request: final httpReq):
        final result = await _http.request(httpReq);
        await _resolveAndHandleEffects(request.id, result.toBytes());

      case EffectKeyValue(operation: final op):
        final result = await _kv.handle(op);
        await _resolveAndHandleEffects(request.id, result.toBytes());

      case EffectLocation(operation: final op):
        final result = await _location.handle(op);
        await _resolveAndHandleEffects(request.id, result.toBytes());
    }
  }

  Future<void> _resolveAndHandleEffects(int id, Uint8List data) async {
    final effects = await _core.resolve(id: id, data: data);
    await _handleEffects(effects);
  }

  Future<void> _render() async {
    final bytes = await _core.view();
    _viewModel = ViewModel.deserialize(BincodeDeserializer(bytes));
    notifyListeners();
  }

  static ViewModel _initialViewModel() {
    return ViewModel(WorkflowViewModelHome(
      CurrentWeatherResponse(
        coord: const Coord(0, 0),
        weather: const [],
        base: '',
        main: const MainWeather(
          temp: 0,
          feelsLike: 0,
          tempMin: 0,
          tempMax: 0,
          pressure: 0,
          humidity: 0,
        ),
        visibility: 0,
        wind: const Wind(0, 0, null),
        clouds: const Clouds(0),
        dt: 0,
        sys: const Sys(0, 0, '', 0, 0),
        timezone: 0,
        id: 0,
        name: '',
        cod: 0,
      ),
      const [],
    ));
  }
}
