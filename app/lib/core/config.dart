import '../data/local_company_store.dart';
import 'brand.dart';

/// Ma'lumotlar manbasi sozlamasi.
///
/// Hozir to'g'ridan-to'g'ri haqiqiy serverdan olishga sozlandi (useMock = false).
class AppConfig {
  static const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);
  static String apiBaseUrl =
      const String.fromEnvironment('API_URL', defaultValue: Brand.defaultApiUrl);
}

/// Korxona rekvizitlari va aloqa ma'lumotlari (foydalanuvchi tomonidan tahrirlanadigan).
class CompanyInfo {
  static const String defaultName = 'NAMUNA KAFEL';
  static const String defaultShortName = 'Namuna Kafel';
  static const String defaultBusinessType =
      'Kafel va keramogranit savdosi';
  // Namuna Kafel manzili va telefonlari admin tomonidan Sozlamalarda kiritiladi
  static const String defaultAddress = 'Tinchlik ko‘chasi, 10-uy';
  static const List<String> defaultPhones = [
    '+998 (91) 055-56-55',
    '+998 (90) 155-99-55',
  ];

  static String get name => LocalCompanyStore.getName() ?? defaultName;
  static String get shortName => defaultShortName;
  static String get businessType => defaultBusinessType;
  static String get address => LocalCompanyStore.getAddress() ?? defaultAddress;
  static List<String> get phones => LocalCompanyStore.getPhones() ?? defaultPhones;
  static String get phonesFormatted => phones.join('\n');
  static String get phonesInline => phones.join(' | ');
  static String get primaryPhone => phones.isNotEmpty ? phones[0] : '';
}
