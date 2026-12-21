/// Ilova versiyasi va yangilanishlar joyi.
///
/// Har yangi nashrda [build] bittaga oshiriladi (pubspec.yaml dagi +raqam bilan bir xil).
/// Ilova GitHub Releases'dagi eng oxirgi version.json bilan solishtiradi.
abstract final class AppVersion {
  static const int build = 3;
  static const String name = '0.1.3';

  /// Yangilanishlar joylanadigan GitHub ombori (ochiq)
  static const String repo = 'namunakafel-netizen/namuna_kafel_1994';
  static const String windowsAsset = 'Namuna_Kafel_Windows.zip';
  static const String androidAsset = 'Namuna_Kafel.apk';
  static const String windowsExe = 'namuna_kafel.exe';
}
