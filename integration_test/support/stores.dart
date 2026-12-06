// Fakes shared by test/ (through test/support/harness.dart) and
// integration_test/. They live here because `flutter drive` on web builds
// integration_test/ on its own and can't import from test/.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/language.dart';
import 'package:ttfuel_app/session/token_store.dart';

/// Seam 2: token storage, in memory.
class InMemoryTokenStore implements TokenStore {
  InMemoryTokenStore([this.tokens]);
  TokenPair? tokens;

  @override
  Future<TokenPair?> read() async => tokens;

  @override
  Future<void> write(TokenPair pair) async => tokens = pair;

  @override
  Future<void> clear() async => tokens = null;
}

/// Also seam 2: the language choice, kept beside the tokens.
class InMemoryLanguageStore implements LanguageStore {
  InMemoryLanguageStore([this.language]);
  AppLanguage? language;

  @override
  Future<AppLanguage?> read() async => language;

  @override
  Future<void> write(AppLanguage language) async => this.language = language;
}

Finder fieldLabelled(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(TextField));
