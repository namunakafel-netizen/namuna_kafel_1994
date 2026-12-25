/// Brend sozlamalari: Namuna Kafel.
///
/// Namuna Kafel va NTJ bitta kodni ishlatadi; ikkala ombor orasida faqat shu fayl
/// (va app_version.dart, platforma papkalari) farq qiladi.
class Brand {
  static const String id = 'kafel';

  // Nomlar
  static const String appTitle = 'Namuna Kafel';
  static const String headline = 'NAMUNA';
  static const String tagline = 'Kafel va keramogranit';
  static const String upperName = 'NAMUNA KAFEL';
  static const String fullName = 'NAMUNA KAFEL';
  static const String waybillName = 'NAMUNA KAFEL · ERP';

  // Rasmlar (fullLogoAsset bo'sh bo'lsa, kirish oynasida yozuvli logo chiqadi)
  static const String appIconAsset = 'assets/app_icon.png';
  static const String fullLogoAsset = 'assets/logo_full.jpg';

  // Server va lokal xotira (eski kalitlar: foydalanuvchilar hisobdan chiqib ketmaydi)
  static const String defaultApiUrl = 'https://namuna-kafel.onrender.com';
  static const String storageFolder = 'namuna_kafel';
  static const String sessionPrefKey = 'namuna_kafel_session_v1';
  static const String securityPrefKey = 'namuna_kafel_security_v1';
  static const String workStatePrefix = 'kafel_work_state_user_';
  static const String cachePrefix = 'kafel_cache_';
  static const String deviceKeyPref = 'kafel_device_mk_v1';

  // Korxona rekvizitlari (Sozlamalarda o'zgartirilmaguncha)
  static const String companyName = 'NAMUNA KAFEL';
  static const String companyShortName = 'Namuna Kafel';
  static const String companyBusinessType = 'Kafel va keramogranit savdosi';
  static const String companyAddress = 'Tinchlik ko‘chasi, 10-uy';
  static const List<String> companyPhones = [
    '+998 (91) 055-56-55',
    '+998 (90) 155-99-55',
  ];

  // Mahsulot QR yorlig'i
  static const String qrLabelTitle = 'NAMUNA KAFEL';
  static const String qrLabelBrand = 'NAMUNA KAFEL';

  // Chek
  static const String receiptQrPrefix = 'KAFEL';
  static const bool receiptShowsUsd = false;
  static const bool rawPosReceipt = true; // POS-80 ga drayversiz RAW ESC/POS (o'zgartirilmasin)
  static const int receiptLogoHtml58 = 88;
  static const int receiptLogoHtml80 = 112;
  static const double receiptLogoPdf58 = 58;
  static const double receiptLogoPdf80 = 76;

  // Dollar (USD): kurs belgisi, kassada dollarda to'lash, narxni dollarda kiritish
  static const bool usesUsd = true; // ilovada dollar ishlaydi; chekda esa chiqmaydi (receiptShowsUsd)

  // Bo'limlar
  static const bool studioEnabled = false; // AI Reklama Studio
}
