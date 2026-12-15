import 'dart:ui' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const supportedAppLocales = [Locale('fr'), Locale('en')];

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

class LanguageController extends Notifier<Locale> {
  static const _storageKey = 'app_locale';

  @override
  Locale build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final code = prefs.getString(_storageKey);
    return code == null ? const Locale('fr') : Locale(code);
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    await ref.read(sharedPreferencesProvider).setString(_storageKey, locale.languageCode);
  }
}

final languageProvider = NotifierProvider<LanguageController, Locale>(LanguageController.new);
