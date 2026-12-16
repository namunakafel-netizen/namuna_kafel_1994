import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import '../core/brand.dart';
import '../core/local_crypto.dart';
import 'local_storage_service.dart';

/// Xodimlar ilova qulfi (PIN-kod) ma'lumotlarini lokal xotirada saqlash.
/// Android, Windows va Vebda doimiy va ishonchli saqlanadi.
class LocalSecurityStore {
  static const String _prefKey = 'namuna_kafel_security_v1';

  static File? _getDesktopFile() {
    if (kIsWeb) return null;
    try {
      final appData = Platform.environment['APPDATA'] ??
          Platform.environment['HOME'] ??
          Directory.systemTemp.path;
      final dir = Directory('$appData/${Brand.storageFolder}');
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return File('${dir.path}/app_security.json');
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _readData() {
    try {
      String? text = LocalStorageService.getString(_prefKey);
      if (text == null || text.trim().isEmpty) {
        final f = _getDesktopFile();
        if (f != null && f.existsSync()) {
          text = f.readAsStringSync();
          if (text.trim().isNotEmpty) {
            LocalStorageService.setString(_prefKey, text);
          }
        }
      }
      if (text == null || text.trim().isEmpty) return {};
      return jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static void _writeData(Map<String, dynamic> data) {
    try {
      final jsonStr = jsonEncode(data);
      LocalStorageService.setString(_prefKey, jsonStr);
      final f = _getDesktopFile();
      if (f != null) {
        f.writeAsStringSync(jsonStr);
      }
    } catch (_) {}
  }

  /// Foydalanuvchi maxsus PIN kod o'rnatganligini tekshirish
  static bool hasCustomPin(int userId) {
    final data = _readData();
    final pins = data['pins'] as Map<String, dynamic>?;
    if (pins == null) return false;
    final userMap = pins['$userId'] as Map<String, dynamic>?;
    if (userMap == null) return false;
    final hash = userMap['pin_hash'] as String?;
    if (hash != null && hash.startsWith('s256\$')) return true;
    final legacyPin = userMap['pin'] as String?;
    return legacyPin != null && legacyPin.trim().length >= 4;
  }

  /// Foydalanuvchi PIN kodi mavjudmi (har doim kamida standart 1234 mavjud)
  static bool hasPin(int userId) => true;

  /// Kiritilgan PIN kodni tekshirish (xeshlangan holda; eski ochiq PIN avtomatik xeshga o'tkaziladi)
  static bool verifyPin(int userId, String enteredPin) {
    final candidate = enteredPin.trim();
    if (candidate.isEmpty) return false;
    final data = _readData();
    final pins = data['pins'] as Map<String, dynamic>?;
    final userMap = pins?['$userId'] as Map<String, dynamic>?;
    if (userMap != null) {
      final hash = userMap['pin_hash'] as String?;
      if (hash != null && hash.startsWith('s256\$')) {
        return LocalCrypto.verifyPinHash(candidate, hash);
      }
      final legacyPin = userMap['pin'] as String?;
      if (legacyPin != null && legacyPin.trim().length >= 4) {
        final ok = LocalCrypto.constantTimeEquals(
          utf8.encode(legacyPin.trim()),
          utf8.encode(candidate),
        );
        if (ok) {
          // Eski ochiq matnli PIN ni darhol xeshga ko'chirish
          savePin(
            userId: userId,
            pin: candidate,
            enabled: (userMap['enabled'] as bool?) ?? true,
          );
        }
        return ok;
      }
    }
    return candidate == '1234';
  }

  /// Ilova qulfi faolligini tekshirish (har doim faol)
  static bool isLockEnabled(int userId) {
    final data = _readData();
    final pins = data['pins'] as Map<String, dynamic>?;
    if (pins != null) {
      final userMap = pins['$userId'] as Map<String, dynamic>?;
      if (userMap != null) {
        final enabled = userMap['enabled'] as bool?;
        if (enabled != null) return enabled;
      }
    }
    return true; // Standart: 4 talik PIN kod bilan himoyalangan
  }

  /// Yangi PIN kodni faqat xesh ko'rinishida saqlash (ochiq matn yozilmaydi)
  static void savePin({required int userId, required String pin, bool enabled = true}) {
    final data = _readData();
    final pins = (data['pins'] as Map<String, dynamic>?) ?? {};
    pins['$userId'] = {
      'pin_hash': LocalCrypto.hashPin(pin.trim()),
      'enabled': enabled,
      'updated_at': DateTime.now().toIso8601String(),
    };
    data['pins'] = pins;
    _writeData(data);
  }

  /// Qulfni vaqtincha yoqish yoki o'chirish
  static void setLockEnabled({required int userId, required bool enabled}) {
    final data = _readData();
    final pins = (data['pins'] as Map<String, dynamic>?) ?? {};
    final userMap = pins['$userId'] as Map<String, dynamic>? ?? {};
    userMap['enabled'] = enabled;
    userMap['updated_at'] = DateTime.now().toIso8601String();
    pins['$userId'] = userMap;
    data['pins'] = pins;
    _writeData(data);
  }

  /// PIN kodni o'chirish (standart 1234 ga qaytarish)
  static void removePin(int userId) {
    final data = _readData();
    final pins = data['pins'] as Map<String, dynamic>?;
    if (pins != null && pins.containsKey('$userId')) {
      pins.remove('$userId');
      data['pins'] = pins;
      _writeData(data);
    }
  }
}
