import 'dart:typed_data';

import 'bincode.dart';

// ---------------------------------------------------------------------------
// Shared primitive types
// ---------------------------------------------------------------------------

class Location {
  final double lat;
  final double lon;

  const Location(this.lat, this.lon);

  void serialize(BincodeSerializer s) {
    s.serializeF64(lat);
    s.serializeF64(lon);
  }

  static Location deserialize(BincodeDeserializer d) =>
      Location(d.deserializeF64(), d.deserializeF64());
}

// ---------------------------------------------------------------------------
// Events  (serialize only — Dart → Rust)
// ---------------------------------------------------------------------------

sealed class Event {
  void serialize(BincodeSerializer s);

  Uint8List toBytes() {
    final s = BincodeSerializer();
    serialize(s);
    return s.toBytes();
  }
}

class EventNavigate extends Event {
  final Workflow workflow;
  EventNavigate(this.workflow);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(0);
    workflow.serialize(s);
  }
}

class EventHome extends Event {
  final WeatherEvent weatherEvent;
  EventHome(this.weatherEvent);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    weatherEvent.serialize(s);
  }
}

class EventFavorites extends Event {
  final FavoritesEvent favoritesEvent;
  EventFavorites(this.favoritesEvent);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(2);
    favoritesEvent.serialize(s);
  }
}

// --- Workflow enum ---

sealed class Workflow {
  void serialize(BincodeSerializer s);
}

class WorkflowHome extends Workflow {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(0);
}

class WorkflowFavorites extends Workflow {
  final FavoritesState state;
  WorkflowFavorites(this.state);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    state.serialize(s);
  }
}

class WorkflowAddFavorite extends Workflow {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(2);
}

// --- FavoritesState enum ---

sealed class FavoritesState {
  void serialize(BincodeSerializer s);
}

class FavoritesStateIdle extends FavoritesState {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(0);
}

class FavoritesStateConfirmDelete extends FavoritesState {
  final Location location;
  FavoritesStateConfirmDelete(this.location);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    location.serialize(s);
  }
}

// --- WeatherEvent enum (only Show is serializable) ---

sealed class WeatherEvent {
  void serialize(BincodeSerializer s);
}

class WeatherEventShow extends WeatherEvent {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(0);
}

// --- FavoritesEvent enum ---

sealed class FavoritesEvent {
  void serialize(BincodeSerializer s);
}

class FavoritesEventDeletePressed extends FavoritesEvent {
  final Location location;
  FavoritesEventDeletePressed(this.location);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(0);
    location.serialize(s);
  }
}

class FavoritesEventDeleteConfirmed extends FavoritesEvent {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(1);
}

class FavoritesEventDeleteCancelled extends FavoritesEvent {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(2);
}

class FavoritesEventSearch extends FavoritesEvent {
  final String query;
  FavoritesEventSearch(this.query);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(3);
    s.serializeStr(query);
  }
}

class FavoritesEventSubmit extends FavoritesEvent {
  final GeocodingResponse response;
  FavoritesEventSubmit(this.response);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(4);
    response.serialize(s);
  }
}

class FavoritesEventCancel extends FavoritesEvent {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(5);
}

class FavoritesEventRestore extends FavoritesEvent {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(6);
}

// ---------------------------------------------------------------------------
// Effects / Requests  (deserialize — Rust → Dart)
// ---------------------------------------------------------------------------

class Request {
  final int id;
  final Effect effect;

  const Request(this.id, this.effect);

  static Request deserialize(BincodeDeserializer d) {
    final id = d.deserializeU32();
    final effect = Effect.deserialize(d);
    return Request(id, effect);
  }
}

List<Request> deserializeRequests(Uint8List bytes) {
  final d = BincodeDeserializer(bytes);
  final len = d.deserializeLen();
  return List.generate(len, (_) => Request.deserialize(d));
}

sealed class Effect {
  static Effect deserialize(BincodeDeserializer d) {
    final idx = d.deserializeVariantIndex();
    return switch (idx) {
      0 => EffectRender(),
      1 => EffectKeyValue(KeyValueOperation.deserialize(d)),
      2 => EffectHttp(HttpRequest.deserialize(d)),
      3 => EffectLocation(LocationOperation.deserialize(d)),
      _ => throw ArgumentError('Unknown Effect variant $idx'),
    };
  }
}

class EffectRender extends Effect {}

class EffectKeyValue extends Effect {
  final KeyValueOperation operation;
  EffectKeyValue(this.operation);
}

class EffectHttp extends Effect {
  final HttpRequest request;
  EffectHttp(this.request);
}

class EffectLocation extends Effect {
  final LocationOperation operation;
  EffectLocation(this.operation);
}

// --- LocationOperation ---

sealed class LocationOperation {
  static LocationOperation deserialize(BincodeDeserializer d) {
    final idx = d.deserializeVariantIndex();
    return switch (idx) {
      0 => LocationOperationIsEnabled(),
      1 => LocationOperationGetLocation(),
      _ => throw ArgumentError('Unknown LocationOperation variant $idx'),
    };
  }
}

class LocationOperationIsEnabled extends LocationOperation {}
class LocationOperationGetLocation extends LocationOperation {}

// --- LocationResult (serialize — Dart → Rust) ---

sealed class LocationResult {
  void serialize(BincodeSerializer s);

  Uint8List toBytes() {
    final s = BincodeSerializer();
    serialize(s);
    return s.toBytes();
  }
}

class LocationResultEnabled extends LocationResult {
  final bool enabled;
  LocationResultEnabled(this.enabled);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(0);
    s.serializeBool(enabled);
  }
}

class LocationResultLocation extends LocationResult {
  final Location? location;
  LocationResultLocation(this.location);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    s.serializeOptionTag(location != null);
    location?.serialize(s);
  }
}

// --- HttpRequest (deserialize) ---

class HttpRequest {
  final String method;
  final String url;
  final List<HttpHeader> headers;
  final List<int> body;

  const HttpRequest(this.method, this.url, this.headers, this.body);

  static HttpRequest deserialize(BincodeDeserializer d) {
    final method = d.deserializeStr();
    final url = d.deserializeStr();
    final headerLen = d.deserializeLen();
    final headers =
        List.generate(headerLen, (_) => HttpHeader.deserialize(d));
    final body = d.deserializeBytes();
    return HttpRequest(method, url, headers, body);
  }
}

class HttpHeader {
  final String name;
  final String value;

  const HttpHeader(this.name, this.value);

  static HttpHeader deserialize(BincodeDeserializer d) =>
      HttpHeader(d.deserializeStr(), d.deserializeStr());

  void serialize(BincodeSerializer s) {
    s.serializeStr(name);
    s.serializeStr(value);
  }
}

// --- HttpResult / HttpResponse (serialize — Dart → Rust) ---

sealed class HttpResult {
  void serialize(BincodeSerializer s);

  Uint8List toBytes() {
    final s = BincodeSerializer();
    serialize(s);
    return s.toBytes();
  }
}

class HttpResultOk extends HttpResult {
  final HttpResponse response;
  HttpResultOk(this.response);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(0);
    response.serialize(s);
  }
}

class HttpResultErr extends HttpResult {
  final HttpError error;
  HttpResultErr(this.error);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    error.serialize(s);
  }
}

class HttpResponse {
  final int status;
  final List<HttpHeader> headers;
  final List<int> body;

  const HttpResponse(this.status, this.headers, this.body);

  void serialize(BincodeSerializer s) {
    s.serializeU16(status);
    s.serializeLen(headers.length);
    for (final h in headers) {
      h.serialize(s);
    }
    s.serializeBytes(body);
  }
}

sealed class HttpError {
  void serialize(BincodeSerializer s);
}

class HttpErrorTimeout extends HttpError {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(0);
}

class HttpErrorUrl extends HttpError {
  final String message;
  HttpErrorUrl(this.message);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    s.serializeStr(message);
  }
}

class HttpErrorIo extends HttpError {
  final String message;
  HttpErrorIo(this.message);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(2);
    s.serializeStr(message);
  }
}

// --- KeyValueOperation (deserialize) ---

sealed class KeyValueOperation {
  static KeyValueOperation deserialize(BincodeDeserializer d) {
    final idx = d.deserializeVariantIndex();
    return switch (idx) {
      0 => KvGet(d.deserializeStr()),
      1 => KvSet(d.deserializeStr(), d.deserializeBytes()),
      2 => KvDelete(d.deserializeStr()),
      3 => KvExists(d.deserializeStr()),
      4 => KvListKeys(d.deserializeStr(), d.deserializeU64()),
      _ => throw ArgumentError('Unknown KeyValueOperation variant $idx'),
    };
  }
}

class KvGet extends KeyValueOperation {
  final String key;
  KvGet(this.key);
}

class KvSet extends KeyValueOperation {
  final String key;
  final Uint8List value;
  KvSet(this.key, this.value);
}

class KvDelete extends KeyValueOperation {
  final String key;
  KvDelete(this.key);
}

class KvExists extends KeyValueOperation {
  final String key;
  KvExists(this.key);
}

class KvListKeys extends KeyValueOperation {
  final String prefix;
  final int cursor;
  KvListKeys(this.prefix, this.cursor);
}

// --- KeyValueResult (serialize — Dart → Rust) ---

sealed class KeyValueResult {
  void serialize(BincodeSerializer s);

  Uint8List toBytes() {
    final s = BincodeSerializer();
    serialize(s);
    return s.toBytes();
  }
}

class KeyValueResultOk extends KeyValueResult {
  final KeyValueResponse response;
  KeyValueResultOk(this.response);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(0);
    response.serialize(s);
  }
}

sealed class KeyValueResponse {
  void serialize(BincodeSerializer s);
}

class KvResponseGet extends KeyValueResponse {
  final KvValue value;
  KvResponseGet(this.value);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(0);
    value.serialize(s);
  }
}

class KvResponseSet extends KeyValueResponse {
  final KvValue previous;
  KvResponseSet(this.previous);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    previous.serialize(s);
  }
}

class KvResponseDelete extends KeyValueResponse {
  final KvValue previous;
  KvResponseDelete(this.previous);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(2);
    previous.serialize(s);
  }
}

class KvResponseExists extends KeyValueResponse {
  final bool isPresent;
  KvResponseExists(this.isPresent);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(3);
    s.serializeBool(isPresent);
  }
}

class KvResponseListKeys extends KeyValueResponse {
  final List<String> keys;
  final int nextCursor;
  KvResponseListKeys(this.keys, this.nextCursor);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(4);
    s.serializeLen(keys.length);
    for (final k in keys) {
      s.serializeStr(k);
    }
    s.serializeU64(nextCursor);
  }
}

sealed class KvValue {
  void serialize(BincodeSerializer s);
}

class KvValueNone extends KvValue {
  @override
  void serialize(BincodeSerializer s) => s.serializeVariantIndex(0);
}

class KvValueBytes extends KvValue {
  final List<int> bytes;
  KvValueBytes(this.bytes);

  @override
  void serialize(BincodeSerializer s) {
    s.serializeVariantIndex(1);
    s.serializeLen(bytes.length);
    for (final b in bytes) {
      s.serializeU8(b);
    }
  }
}

// ---------------------------------------------------------------------------
// ViewModel  (deserialize — Rust → Dart)
// ---------------------------------------------------------------------------

class ViewModel {
  final WorkflowViewModel workflow;

  const ViewModel(this.workflow);

  static ViewModel deserialize(BincodeDeserializer d) =>
      ViewModel(WorkflowViewModel.deserialize(d));
}

sealed class WorkflowViewModel {
  static WorkflowViewModel deserialize(BincodeDeserializer d) {
    final idx = d.deserializeVariantIndex();
    return switch (idx) {
      0 => WorkflowViewModelHome.deserialize(d),
      1 => WorkflowViewModelFavorites.deserialize(d),
      2 => WorkflowViewModelAddFavorite.deserialize(d),
      _ => throw ArgumentError('Unknown WorkflowViewModel variant $idx'),
    };
  }
}

class WorkflowViewModelHome extends WorkflowViewModel {
  final CurrentWeatherResponse weatherData;
  final List<FavoriteView> favorites;

  WorkflowViewModelHome(this.weatherData, this.favorites);

  static WorkflowViewModelHome deserialize(BincodeDeserializer d) {
    final wd = CurrentWeatherResponse.deserialize(d);
    final favLen = d.deserializeLen();
    final favs =
        List.generate(favLen, (_) => FavoriteView.deserialize(d));
    return WorkflowViewModelHome(wd, favs);
  }
}

class WorkflowViewModelFavorites extends WorkflowViewModel {
  final List<FavoriteView> favorites;
  final Location? deleteConfirmation;

  WorkflowViewModelFavorites(this.favorites, this.deleteConfirmation);

  static WorkflowViewModelFavorites deserialize(BincodeDeserializer d) {
    final favLen = d.deserializeLen();
    final favs =
        List.generate(favLen, (_) => FavoriteView.deserialize(d));
    final hasDelete = d.deserializeOptionTag();
    final deleteLoc = hasDelete ? Location.deserialize(d) : null;
    return WorkflowViewModelFavorites(favs, deleteLoc);
  }
}

class WorkflowViewModelAddFavorite extends WorkflowViewModel {
  final List<GeocodingResponse>? searchResults;

  WorkflowViewModelAddFavorite(this.searchResults);

  static WorkflowViewModelAddFavorite deserialize(BincodeDeserializer d) {
    final hasList = d.deserializeOptionTag();
    List<GeocodingResponse>? results;
    if (hasList) {
      final len = d.deserializeLen();
      results = List.generate(
          len, (_) => GeocodingResponse.deserialize(d));
    }
    return WorkflowViewModelAddFavorite(results);
  }
}

// --- FavoriteView ---

class FavoriteView {
  final String name;
  final Location location;
  final CurrentWeatherResponse? current;

  const FavoriteView(this.name, this.location, this.current);

  static FavoriteView deserialize(BincodeDeserializer d) {
    final name = d.deserializeStr();
    final loc = Location.deserialize(d);
    final hasCurrent = d.deserializeOptionTag();
    final current =
        hasCurrent ? CurrentWeatherResponse.deserialize(d) : null;
    return FavoriteView(name, loc, current);
  }
}

// --- GeocodingResponse ---

class GeocodingResponse {
  final String name;
  final String? country;
  final String? state;
  final double lat;
  final double lon;

  const GeocodingResponse({
    required this.name,
    this.country,
    this.state,
    required this.lat,
    required this.lon,
  });

  void serialize(BincodeSerializer s) {
    s.serializeStr(name);
    _serializeOptionLocalNames(s, null);
    s.serializeF64(lat);
    s.serializeF64(lon);
    s.serializeStr(country ?? '');
    _serializeOptionString(s, state);
  }

  static GeocodingResponse deserialize(BincodeDeserializer d) {
    final name = d.deserializeStr();
    _deserializeOptionLocalNames(d); // skip local_names
    final lat = d.deserializeF64();
    final lon = d.deserializeF64();
    final country = d.deserializeStr();
    final hasState = d.deserializeOptionTag();
    final state = hasState ? d.deserializeStr() : null;
    return GeocodingResponse(
      name: name,
      country: country,
      state: state,
      lat: lat,
      lon: lon,
    );
  }
}

void _serializeOptionString(BincodeSerializer s, String? v) {
  s.serializeOptionTag(v != null);
  if (v != null) s.serializeStr(v);
}

/// LocalNames is a struct with ~38 Option<String> fields.
/// We serialize `None` for every field since we don't need local names in the
/// Flutter shell.
void _serializeOptionLocalNames(BincodeSerializer s, Object? _) {
  s.serializeOptionTag(false);
}

/// Skip over the serialized Option<LocalNames> without allocating.
void _deserializeOptionLocalNames(BincodeDeserializer d) {
  final hasNames = d.deserializeOptionTag();
  if (!hasNames) return;
  const fieldCount = 38;
  for (var i = 0; i < fieldCount; i++) {
    final hasField = d.deserializeOptionTag();
    if (hasField) d.deserializeStr();
  }
}

// --- CurrentWeatherResponse ---

class CurrentWeatherResponse {
  final Coord coord;
  final List<WeatherData> weather;
  final String base;
  final MainWeather main;
  final int visibility;
  final Wind wind;
  final Clouds clouds;
  final int dt;
  final Sys sys;
  final int timezone;
  final int id;
  final String name;
  final int cod;

  const CurrentWeatherResponse({
    required this.coord,
    required this.weather,
    required this.base,
    required this.main,
    required this.visibility,
    required this.wind,
    required this.clouds,
    required this.dt,
    required this.sys,
    required this.timezone,
    required this.id,
    required this.name,
    required this.cod,
  });

  static CurrentWeatherResponse deserialize(BincodeDeserializer d) {
    final coord = Coord.deserialize(d);
    final wLen = d.deserializeLen();
    final weather =
        List.generate(wLen, (_) => WeatherData.deserialize(d));
    final base = d.deserializeStr();
    final main = MainWeather.deserialize(d);
    final visibility = d.deserializeU64();
    final wind = Wind.deserialize(d);
    final clouds = Clouds.deserialize(d);
    final dt = d.deserializeU64();
    final sys = Sys.deserialize(d);
    final timezone = d.deserializeI64();
    final id = d.deserializeU64();
    final name = d.deserializeStr();
    final cod = d.deserializeU64();
    return CurrentWeatherResponse(
      coord: coord,
      weather: weather,
      base: base,
      main: main,
      visibility: visibility,
      wind: wind,
      clouds: clouds,
      dt: dt,
      sys: sys,
      timezone: timezone,
      id: id,
      name: name,
      cod: cod,
    );
  }
}

class Coord {
  final double lat;
  final double lon;

  const Coord(this.lat, this.lon);

  static Coord deserialize(BincodeDeserializer d) =>
      Coord(d.deserializeF64(), d.deserializeF64());
}

class WeatherData {
  final int id;
  final String main;
  final String description;
  final String icon;

  const WeatherData(this.id, this.main, this.description, this.icon);

  static WeatherData deserialize(BincodeDeserializer d) => WeatherData(
        d.deserializeU64(),
        d.deserializeStr(),
        d.deserializeStr(),
        d.deserializeStr(),
      );
}

class MainWeather {
  final double temp;
  final double feelsLike;
  final double tempMin;
  final double tempMax;
  final int pressure;
  final int humidity;

  const MainWeather({
    required this.temp,
    required this.feelsLike,
    required this.tempMin,
    required this.tempMax,
    required this.pressure,
    required this.humidity,
  });

  static MainWeather deserialize(BincodeDeserializer d) => MainWeather(
        temp: d.deserializeF64(),
        feelsLike: d.deserializeF64(),
        tempMin: d.deserializeF64(),
        tempMax: d.deserializeF64(),
        pressure: d.deserializeU64(),
        humidity: d.deserializeU64(),
      );
}

class Wind {
  final double speed;
  final int deg;
  final double? gust;

  const Wind(this.speed, this.deg, this.gust);

  static Wind deserialize(BincodeDeserializer d) {
    final speed = d.deserializeF64();
    final deg = d.deserializeI64();
    final hasGust = d.deserializeOptionTag();
    final gust = hasGust ? d.deserializeF64() : null;
    return Wind(speed, deg, gust);
  }
}

class Clouds {
  final int all;

  const Clouds(this.all);

  static Clouds deserialize(BincodeDeserializer d) =>
      Clouds(d.deserializeI64());
}

class Sys {
  final int type_;
  final int id;
  final String country;
  final int sunrise;
  final int sunset;

  const Sys(this.type_, this.id, this.country, this.sunrise, this.sunset);

  static Sys deserialize(BincodeDeserializer d) => Sys(
        d.deserializeU64(),
        d.deserializeU64(),
        d.deserializeStr(),
        d.deserializeU64(),
        d.deserializeU64(),
      );
}
