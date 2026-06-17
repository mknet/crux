import 'dart:convert';
import 'dart:typed_data';

/// Bincode v1 (serde-compatible) serializer.
///
/// Matches the format used by `bincode = "1.3"` in crux_core:
///   - fixed-width little-endian integers
///   - lengths as u64 LE
///   - enum variant index as u32 LE
///   - Option tag as single byte (0 = None, 1 = Some)
class BincodeSerializer {
  final _buf = BytesBuilder();

  void serializeU8(int v) => _buf.addByte(v & 0xFF);

  void serializeU16(int v) {
    final bd = ByteData(2)..setUint16(0, v, Endian.little);
    _buf.add(bd.buffer.asUint8List());
  }

  void serializeU32(int v) {
    final bd = ByteData(4)..setUint32(0, v, Endian.little);
    _buf.add(bd.buffer.asUint8List());
  }

  void serializeU64(int v) {
    final bd = ByteData(8)..setUint64(0, v, Endian.little);
    _buf.add(bd.buffer.asUint8List());
  }

  void serializeI64(int v) {
    final bd = ByteData(8)..setInt64(0, v, Endian.little);
    _buf.add(bd.buffer.asUint8List());
  }

  void serializeF64(double v) {
    final bd = ByteData(8)..setFloat64(0, v, Endian.little);
    _buf.add(bd.buffer.asUint8List());
  }

  void serializeBool(bool v) => _buf.addByte(v ? 1 : 0);

  void serializeLen(int len) => serializeU64(len);

  void serializeVariantIndex(int idx) => serializeU32(idx);

  void serializeOptionTag(bool isSome) => serializeBool(isSome);

  void serializeStr(String v) {
    final bytes = utf8.encode(v);
    serializeLen(bytes.length);
    _buf.add(bytes);
  }

  void serializeBytes(List<int> v) {
    serializeLen(v.length);
    _buf.add(v);
  }

  Uint8List toBytes() => _buf.toBytes();
}

/// Bincode v1 (serde-compatible) deserializer.
class BincodeDeserializer {
  final ByteData _data;
  int _offset = 0;

  BincodeDeserializer(Uint8List bytes)
      : _data = bytes.buffer.asByteData(bytes.offsetInBytes, bytes.length);

  int get offset => _offset;

  int deserializeU8() => _data.getUint8(_offset++);

  int deserializeU16() {
    final v = _data.getUint16(_offset, Endian.little);
    _offset += 2;
    return v;
  }

  int deserializeU32() {
    final v = _data.getUint32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  int deserializeU64() {
    final v = _data.getUint64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  int deserializeI64() {
    final v = _data.getInt64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  double deserializeF64() {
    final v = _data.getFloat64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  bool deserializeBool() => deserializeU8() != 0;

  int deserializeLen() => deserializeU64();

  int deserializeVariantIndex() => deserializeU32();

  bool deserializeOptionTag() => deserializeBool();

  String deserializeStr() {
    final len = deserializeLen();
    final bytes = Uint8List.view(_data.buffer, _data.offsetInBytes + _offset, len);
    _offset += len;
    return utf8.decode(bytes);
  }

  Uint8List deserializeBytes() {
    final len = deserializeLen();
    final bytes = Uint8List.view(_data.buffer, _data.offsetInBytes + _offset, len);
    _offset += len;
    return Uint8List.fromList(bytes);
  }
}
