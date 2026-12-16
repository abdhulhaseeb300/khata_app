import 'package:flutter/material.dart';
import '../localization/app_localization.dart';

class LanguageProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;
  bool get isUrdu => _locale.languageCode == 'ur';

  AppLocalizations get localizations => AppLocalizations(isUrdu);

  void toggleLanguage() {
    _locale = isUrdu ? const Locale('en') : const Locale('ur');
    notifyListeners();
  }
}