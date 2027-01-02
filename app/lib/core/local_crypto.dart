import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../data/local_storage_service.dart';
import 'brand.dart';
import 'dpapi_bridge_stub.dart' if (dart.library.ffi) 'dpapi_bridge_io.dart';

/// Lokal PIN kodlarni xavfsiz (salt + ko'p bosqichli SHA-256) xeshlash va
/// sessiya/kesh ma'lumotlarini Encrypt-then-MAC (SHA-256-CTR + HMAC-SHA256 + Windows DPAPI)
/// orqali shifrlash. Tashqi kripto paketlarsiz sof Dart implementatsiyasi.
class LocalCrypto {
  static const int _pinRounds = 5000;
  static const String _encPrefix = 'enc\$v1\$';
  static const String _masterPrefKey = Brand.deviceKeyPref;
  static Uint8List? _cachedMasterKey;

  static void resetMasterKeyForTest() {
    _cachedMasterKey = null;
  }

  static bool isSealed(String text) => text.trimLeft().startsWith(_encPrefix);

  static Uint8List _getOrCreateMasterKey() {
    if (_cachedMasterKey != null) return _cachedMasterKey!;

    String? encoded = LocalStorageService.getString(_masterPrefKey);
    if (encoded == null || encoded.trim().isEmpty) {
      encoded = DpapiBridge.readKeyFile(Brand.storageFolder);
      if (encoded != null && encoded.isNotEmpty) {
        LocalStorageService.setString(_masterPrefKey, encoded);
      }
    }

    if (encoded != null && encoded.isNotEmpty) {
      final decoded = _decodeStoredMasterKey(encoded);
      if (decoded != null && decoded.length == 32) {
        _cachedMasterKey = decoded;
        return decoded;
      }
    }

    final rng = Random.secure();
    final fresh = Uint8List.fromList(List<int>.generate(32, (_) => rng.nextInt(256)));
    String toStore;
    final dpapiProtected = DpapiBridge.protect(fresh);
    if (dpapiProtected != null) {
      toStore = 'dpapi\$${base64UrlEncode(dpapiProtected)}';
    } else {
      toStore = 'raw\$${base64UrlEncode(fresh)}';
    }
    LocalStorageService.setString(_masterPrefKey, toStore);
    DpapiBridge.writeKeyFile(Brand.storageFolder, toStore);
    _cachedMasterKey = fresh;
    return fresh;
  }

  static Uint8List? _decodeStoredMasterKey(String encoded) {
    try {
      final trimmed = encoded.trim();
      if (trimmed.startsWith('dpapi\$')) {
        final blob = base64Url.decode(trimmed.substring('dpapi\$'.length));
        return DpapiBridge.unprotect(Uint8List.fromList(blob));
      }
      if (trimmed.startsWith('raw\$')) {
        return Uint8List.fromList(base64Url.decode(trimmed.substring('raw\$'.length)));
      }
    } catch (_) {}
    return null;
  }

  static Uint8List hmacSha256(List<int> key, List<int> data) =>
      _hmacSha256Two(key, data, null);

  static Uint8List _hmacSha256Two(List<int> key, List<int> part1, List<int>? part2) {
    const blockSize = 64;
    final k = key.length > blockSize ? sha256Bytes(key) : key;
    final paddedKey = Uint8List(blockSize);
    for (var i = 0; i < k.length; i++) {
      paddedKey[i] = k[i];
    }
    final iPad = Uint8List(blockSize);
    final oPad = Uint8List(blockSize);
    for (var i = 0; i < blockSize; i++) {
      iPad[i] = paddedKey[i] ^ 0x36;
      oPad[i] = paddedKey[i] ^ 0x5c;
    }
    final inner = _Sha256()
      ..update(iPad)
      ..update(part1);
    if (part2 != null) inner.update(part2);
    final innerDigest = inner.finish();

    final outer = _Sha256()
      ..update(oPad)
      ..update(innerDigest);
    return outer.finish();
  }

  static Uint8List _ctrCrypt(Uint8List encKey, List<int> nonce, List<int> input) {
    final out = Uint8List(input.length);
    final blockIn = Uint8List(encKey.length + nonce.length + 4);
    blockIn.setAll(0, encKey);
    blockIn.setAll(encKey.length, nonce);
    final counterOff = encKey.length + nonce.length;
    final hasher = _Sha256();
    final keystream = Uint8List(32);

    var offset = 0;
    var counter = 0;
    while (offset < input.length) {
      blockIn[counterOff] = (counter >> 24) & 0xff;
      blockIn[counterOff + 1] = (counter >> 16) & 0xff;
      blockIn[counterOff + 2] = (counter >> 8) & 0xff;
      blockIn[counterOff + 3] = counter & 0xff;
      hasher.reset();
      hasher.update(blockIn);
      hasher.finishInto(keystream);
      final remaining = input.length - offset;
      final take = remaining < 32 ? remaining : 32;
      for (var i = 0; i < take; i++) {
        out[offset + i] = input[offset + i] ^ keystream[i];
      }
      offset += take;
      counter++;
    }
    return out;
  }

  /// Matnni autentifikatsiya qilingan shifrga aylantiradi (`enc$v1$...`).
  static String sealText(String plaintext, {List<int>? customMasterKey}) {
    final master = customMasterKey != null
        ? sha256Bytes(customMasterKey)
        : _getOrCreateMasterKey();
    final encKey = _sha256Two(master, utf8.encode('enc-v1'));
    final macKey = _sha256Two(master, utf8.encode('mac-v1'));

    final rng = Random.secure();
    final nonce = Uint8List(16);
    for (var i = 0; i < 16; i++) {
      nonce[i] = rng.nextInt(256);
    }
    final plainBytes = utf8.encode(plaintext);
    final cipher = _ctrCrypt(encKey, nonce, plainBytes);
    final tag = _hmacSha256Two(macKey, nonce, cipher);
    return '$_encPrefix${base64UrlEncode(nonce)}\$${base64UrlEncode(cipher)}\$${base64UrlEncode(tag)}';
  }

  /// Shifrlangan matnni imzoni tekshirgan holda ochadi.
  /// Agar eski versiyadan qolgan ochiq JSON bo'lsa, moslik uchun uni qaytaradi.
  /// Agar imzo buzilgan (o'zgartirilgan) bo'lsa, `null` qaytaradi.
  static String? unsealText(String stored, {List<int>? customMasterKey}) {
    final trimmed = stored.trim();
    if (trimmed.isEmpty) return null;
    if (!trimmed.startsWith(_encPrefix)) {
      return stored;
    }
    final parts = trimmed.split('\$');
    if (parts.length != 5) return null;
    try {
      final nonce = base64Url.decode(parts[2]);
      final cipher = base64Url.decode(parts[3]);
      final actualTag = base64Url.decode(parts[4]);
      if (nonce.length != 16 || actualTag.length != 32) return null;

      final master = customMasterKey != null
          ? sha256Bytes(customMasterKey)
          : _getOrCreateMasterKey();
      final encKey = _sha256Two(master, utf8.encode('enc-v1'));
      final macKey = _sha256Two(master, utf8.encode('mac-v1'));

      final expectedTag = _hmacSha256Two(macKey, nonce, cipher);
      if (!constantTimeEquals(expectedTag, actualTag)) {
        return null;
      }
      final plainBytes = _ctrCrypt(encKey, nonce, cipher);
      return utf8.decode(plainBytes);
    } catch (_) {
      return null;
    }
  }

  static Uint8List _sha256Two(List<int> a, List<int> b) =>
      (_Sha256()..update(a)..update(b)).finish();

  static String hashPin(String pin) {
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final digest = _derive(utf8.encode(pin), salt, _pinRounds);
    return 's256\$${base64UrlEncode(salt)}\$${base64UrlEncode(digest)}';
  }

  static bool verifyPinHash(String pin, String stored) {
    final parts = stored.split('\$');
    if (parts.length != 3 || parts[0] != 's256') return false;
    try {
      final salt = base64Url.decode(parts[1]);
      final expected = base64Url.decode(parts[2]);
      final actual = _derive(utf8.encode(pin), salt, _pinRounds);
      return constantTimeEquals(actual, expected);
    } catch (_) {
      return false;
    }
  }

  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static Uint8List _derive(List<int> secret, List<int> salt, int rounds) {
    final h = _Sha256();
    h.update(salt);
    h.update(secret);
    final acc = h.finish();
    for (var i = 1; i < rounds; i++) {
      h.reset();
      h.update(acc);
      h.update(salt);
      h.finishInto(acc);
    }
    return acc;
  }

  static Uint8List sha256Bytes(List<int> input) {
    return (_Sha256()..update(input)).finish();
  }
}

/// Zero-copy oqimli FIPS 180-4 SHA-256 — katta keshlar va CTR shifrlashda maksimal tezlik uchun.
class _Sha256 {
  static final Uint32List _k = Uint32List.fromList([
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ]);

  final Uint32List _h = Uint32List(8);
  final Uint32List _w = Uint32List(64);
  final Uint8List _buf = Uint8List(64);
  int _bufLen = 0;
  int _totalBytes = 0;

  _Sha256() {
    reset();
  }

  void reset() {
    _h[0] = 0x6a09e667;
    _h[1] = 0xbb67ae85;
    _h[2] = 0x3c6ef372;
    _h[3] = 0xa54ff53a;
    _h[4] = 0x510e527f;
    _h[5] = 0x9b05688c;
    _h[6] = 0x1f83d9ab;
    _h[7] = 0x5be0cd19;
    _bufLen = 0;
    _totalBytes = 0;
  }

  static int _rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  void _compress(Uint8List chunk, int offset) {
    final w = _w;
    for (var i = 0; i < 16; i++) {
      final j = offset + (i << 2);
      w[i] = ((chunk[j] & 0xff) << 24) |
          ((chunk[j + 1] & 0xff) << 16) |
          ((chunk[j + 2] & 0xff) << 8) |
          (chunk[j + 3] & 0xff);
    }
    for (var i = 16; i < 64; i++) {
      final w15 = w[i - 15];
      final w2 = w[i - 2];
      final s0 = _rotr(w15, 7) ^ _rotr(w15, 18) ^ (w15 >>> 3);
      final s1 = _rotr(w2, 17) ^ _rotr(w2, 19) ^ (w2 >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }
    var a = _h[0], b = _h[1], c = _h[2], d = _h[3];
    var e = _h[4], f = _h[5], g = _h[6], hh = _h[7];
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e) & g);
      final temp1 = (hh + s1 + ch + _k[i] + w[i]) & 0xffffffff;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xffffffff;
      hh = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }
    _h[0] = (_h[0] + a) & 0xffffffff;
    _h[1] = (_h[1] + b) & 0xffffffff;
    _h[2] = (_h[2] + c) & 0xffffffff;
    _h[3] = (_h[3] + d) & 0xffffffff;
    _h[4] = (_h[4] + e) & 0xffffffff;
    _h[5] = (_h[5] + f) & 0xffffffff;
    _h[6] = (_h[6] + g) & 0xffffffff;
    _h[7] = (_h[7] + hh) & 0xffffffff;
  }

  void update(List<int> data) {
    final len = data.length;
    if (len == 0) return;
    _totalBytes += len;
    var offset = 0;

    if (_bufLen > 0) {
      final need = 64 - _bufLen;
      final take = len < need ? len : need;
      for (var i = 0; i < take; i++) {
        _buf[_bufLen + i] = data[i];
      }
      _bufLen += take;
      offset += take;
      if (_bufLen == 64) {
        _compress(_buf, 0);
        _bufLen = 0;
      }
    }

    if (data is Uint8List) {
      while (offset + 64 <= len) {
        _compress(data, offset);
        offset += 64;
      }
    } else {
      while (offset + 64 <= len) {
        for (var i = 0; i < 64; i++) {
          _buf[i] = data[offset + i];
        }
        _compress(_buf, 0);
        offset += 64;
      }
    }

    while (offset < len) {
      _buf[_bufLen++] = data[offset++];
    }
  }

  void finishInto(Uint8List out) {
    final bitLen = _totalBytes * 8;
    _buf[_bufLen++] = 0x80;
    if (_bufLen > 56) {
      while (_bufLen < 64) {
        _buf[_bufLen++] = 0;
      }
      _compress(_buf, 0);
      _bufLen = 0;
    }
    while (_bufLen < 56) {
      _buf[_bufLen++] = 0;
    }
    for (var shift = 56; shift >= 0; shift -= 8) {
      _buf[_bufLen++] = (bitLen >> shift) & 0xff;
    }
    _compress(_buf, 0);
    _bufLen = 0;

    for (var i = 0; i < 8; i++) {
      final v = _h[i];
      out[i * 4] = (v >> 24) & 0xff;
      out[i * 4 + 1] = (v >> 16) & 0xff;
      out[i * 4 + 2] = (v >> 8) & 0xff;
      out[i * 4 + 3] = v & 0xff;
    }
  }

  Uint8List finish() {
    final out = Uint8List(32);
    finishInto(out);
    return out;
  }
}
