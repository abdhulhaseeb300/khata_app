import 'package:url_launcher/url_launcher.dart';

class WhatsAppHelper {
  /// Formats local numbers (e.g., 0300-1234567 -> 923001234567) for wa.me.
  /// Change defaultCountryCode if targeting another region.
  static String formatForWhatsApp(
      String rawPhone, {
        String defaultCountryCode = '92',
      }) {
    String digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';

    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = '$defaultCountryCode${digits.substring(1)}';
    }
    return digits;
  }

  /// Opens WhatsApp chat directly with the customer's number and pre-filled bill.
  /// Falls back to the SMS app if WhatsApp is not installed.
  static Future<bool> sendBill({
    required String phone,
    required String message,
  }) async {
    final formattedPhone = formatForWhatsApp(phone);
    if (formattedPhone.isEmpty) return false;

    final whatsappUri = Uri.parse(
      'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return true;
    } catch (_) {
      // Fall through to SMS fallback if WhatsApp cannot be launched
    }

    final smsUri = Uri(
      scheme: 'sms',
      path: phone.trim(),
      queryParameters: {'body': message},
    );
    return launchUrl(smsUri, mode: LaunchMode.externalApplication);
  }
}