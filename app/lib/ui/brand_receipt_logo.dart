import 'dart:typed_data';

import '../core/brand.dart';
import 'receipt_logo_data.dart';
import 'receipt_logo_kafel_data.dart';

/// Chekdagi logo: brendga qarab NTJ yoki Namuna Kafel
class BrandReceiptLogo {
  static String get base64PngWhite =>
      Brand.isKafel ? ReceiptLogoDataKafel.base64PngWhite : ReceiptLogoData.base64PngWhite;
  static Uint8List get bytes => Brand.isKafel ? ReceiptLogoDataKafel.bytes : ReceiptLogoData.bytes;
  static Uint8List get bytesWhite => Brand.isKafel ? ReceiptLogoDataKafel.bytesWhite : ReceiptLogoData.bytesWhite;
  static String get alt => Brand.isKafel ? 'Namuna Kafel' : 'NTJ';
}
