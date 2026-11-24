import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The app's languages. [name] is also the API's `Accept-Language` value.
enum AppLanguage {
  my('မြန်မာ'),
  en('English');

  const AppLanguage(this.nativeName);

  /// The language's name in itself, as the language picker shows it.
  final String nativeName;

  /// Burmese, until the person picks another.
  static const fallback = my;

  Locale get locale => Locale(name);
}

/// Where the language choice is kept between app launches.
abstract interface class LanguageStore {
  Future<AppLanguage?> read();
  Future<void> write(AppLanguage language);
}

class SecureLanguageStore implements LanguageStore {
  SecureLanguageStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'language';

  @override
  Future<AppLanguage?> read() async {
    final stored = await _storage.read(key: _key);
    return AppLanguage.values.where((l) => l.name == stored).firstOrNull;
  }

  @override
  Future<void> write(AppLanguage language) =>
      _storage.write(key: _key, value: language.name);
}

final languageStoreProvider = Provider<LanguageStore>(
  (ref) => SecureLanguageStore(),
);

/// The current app language.
class LanguageController extends AsyncNotifier<AppLanguage> {
  LanguageStore get _store => ref.read(languageStoreProvider);

  @override
  Future<AppLanguage> build() async {
    try {
      return await _store.read() ?? AppLanguage.fallback;
    } on Object {
      // Unreadable storage shouldn't keep the app from starting.
      return AppLanguage.fallback;
    }
  }

  /// Switches the app to [language] at once and remembers it.
  Future<void> choose(AppLanguage language) async {
    state = AsyncData(language);
    try {
      await _store.write(language);
    } on Object {
      // Not remembered: the choice still holds until the app is closed.
    }
  }
}

final languageProvider = AsyncNotifierProvider<LanguageController, AppLanguage>(
  LanguageController.new,
);

/// The language to show now: Burmese while the stored choice is still loading.
final currentLanguageProvider = Provider<AppLanguage>(
  (ref) => ref.watch(languageProvider).value ?? AppLanguage.fallback,
);
