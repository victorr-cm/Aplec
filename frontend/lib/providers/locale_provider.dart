import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocaleProvider extends ChangeNotifier {
  static const _storageKey = 'selected_locale';
  static const _defaultLocale = Locale('ca');

  final _storage = const FlutterSecureStorage();
  Locale _locale = _defaultLocale;

  Locale get locale => _locale;

  Future<void> load() async {
    final saved = await _storage.read(key: _storageKey);
    if (saved != null) {
      _locale = Locale(saved);
      notifyListeners();
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    await _storage.write(key: _storageKey, value: locale.languageCode);
    notifyListeners();
  }
}
