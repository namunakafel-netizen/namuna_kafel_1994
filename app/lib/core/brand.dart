/// Brend tanlovi: bitta kod bazasidan ikki xil ilova yig'iladi.
///
///   NTJ (standart):      flutter build windows
///   Namuna Kafel:        flutter build windows --dart-define=BRAND=kafel --dart-define=API_URL=https://...
///
/// Har bir brendning o'z serveri va bazasi bo'ladi (ma'lumotlar aralashmaydi).
class Brand {
  static const String id = String.fromEnvironment('BRAND', defaultValue: 'kafel');
  static const bool isKafel = id == 'kafel';

  /// Ilova nomi (oyna sarlavhasi, login ekrani)
  static const String appTitle = isKafel ? 'Namuna Kafel' : 'NTJ — Namuna Tosh Jilo';

  /// Menyu va login ekranidagi nomlar
  static const String headline = isKafel ? 'NAMUNA' : 'NTJ';
  static const String tagline = isKafel ? 'Kafel va keramogranit' : 'Namuna Tosh Jilo';
  static const String upperName = isKafel ? 'NAMUNA KAFEL' : 'NAMUNA TOSH JILO';
  static const String loginSubline = isKafel ? 'KAFEL' : 'NAMUNA TOSH JILO';
  static const String fullName = isKafel ? 'NAMUNA KAFEL' : 'NTJ — NAMUNA TOSH JILO';
  static const String waybillName = isKafel ? 'NAMUNA KAFEL · ERP' : 'NAMUNA TOSH JILO · NTJ ERP';

  /// Ilova belgisi (login, menyu, PIN ekrani)
  static const String appIconAsset = isKafel ? 'assets/app_icon_kafel.png' : 'assets/app_icon.png';

  /// Kompyuterdagi mahalliy kesh papkasi: ikkala ilova bir kompyuterda bo'lsa aralashmasin
  static const String storageFolder = isKafel ? 'namuna_kafel' : 'stonex_erp';

  /// Server manzili (yig'ishda API_URL berilmasa)
  static const String defaultApiUrl =
      isKafel ? 'https://namuna-kafel.onrender.com' : 'https://stonex-erp-ppwx.onrender.com';
}
