// Checks what `flutter analyze` can't see in the app's strings and pickers:
//
// 1. no key appears twice in an ARB file (JSON allows it silently);
// 2. app_en.arb and app_my.arb carry the same message keys;
// 3. no English string uses a word a glossary lists under _Avoid_;
// 4. every DropdownButtonFormField sets `isExpanded: true`, so a long name
//    from the API fits instead of overflowing the screen.
//
// Run: dart run tool/check_strings.dart   (exits 1 on any problem)

import 'dart:io';

/// ARB keys allowed to use an _Avoid_ word, with the reason.
const _allowed = {
  'recordTransaction': 'record', // "Record" is the verb, not a Transaction.
  'profitAndLoss': 'profit', // The card's title, covering both profits.
};

const _arbDir = 'lib/l10n';
const _glossaries = ['GLOSSARY.md', '../ttfuel-api/GLOSSARY.md'];

final _problems = <String>[];

void main() {
  final en = _readArb('$_arbDir/app_en.arb');
  final my = _readArb('$_arbDir/app_my.arb');
  _checkParity(en, my);
  _checkAvoidWords(en);
  _checkDropdowns();

  if (_problems.isEmpty) {
    stdout.writeln('check_strings: OK');
    return;
  }
  for (final problem in _problems) {
    stderr.writeln(problem);
  }
  exit(1);
}

/// The top-level `"key": "value"` pairs of an ARB file, flagging repeats.
Map<String, String> _readArb(String path) {
  final entries = <String, String>{};
  final topLevel = RegExp(r'^  "([^"]+)"\s*:\s*(.*)$');
  final lines = File(path).readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    final match = topLevel.firstMatch(lines[i]);
    if (match == null) continue;
    final key = match[1]!;
    if (entries.containsKey(key)) {
      _problems.add('$path:${i + 1}: duplicate key "$key"');
    }
    final value = RegExp(r'^"((?:[^"\\]|\\.)*)"').firstMatch(match[2]!);
    entries[key] = value?[1] ?? '';
  }
  return entries;
}

Set<String> _messageKeys(Map<String, String> arb) =>
    arb.keys.where((key) => !key.startsWith('@')).toSet();

void _checkParity(Map<String, String> en, Map<String, String> my) {
  final enKeys = _messageKeys(en);
  final myKeys = _messageKeys(my);
  for (final key in enKeys.difference(myKeys)) {
    _problems.add('$_arbDir/app_my.arb: missing "$key" (in app_en.arb)');
  }
  for (final key in myKeys.difference(enKeys)) {
    _problems.add('$_arbDir/app_en.arb: missing "$key" (in app_my.arb)');
  }
}

/// Every glossary term, and every word or phrase listed to avoid.
({List<String> terms, Map<String, String> avoid}) _readGlossaries() {
  final terms = <String>[];
  final avoid = <String, String>{};
  for (final path in _glossaries) {
    final file = File(path);
    if (!file.existsSync()) continue; // The upstream glossary is optional.
    String? term;
    for (final line in file.readAsLinesSync()) {
      final heading = RegExp(r'^\*\*(.+?)\*\*:').firstMatch(line);
      if (heading != null) {
        term = heading[1]!;
        terms.add(term.toLowerCase());
        // A hyphenated part of a term ("Company-level") stands on its own too.
        terms.addAll(
          term.toLowerCase().split(' ').where((part) => part.contains('-')),
        );
      }
      final listed = RegExp(r'^_Avoid_:\s*(.+)$').firstMatch(line);
      if (listed != null && term != null) {
        for (final word in listed[1]!.split(',')) {
          avoid[word.trim().toLowerCase()] = term;
        }
      }
    }
  }
  return (terms: terms, avoid: avoid);
}

/// Where [phrase] occurs in [text] as whole words; a hyphen joins words, so
/// "company" doesn't occur in "company-wide".
Iterable<Match> _wholeWords(String phrase, String text) =>
    RegExp('(?<![\\w-])${RegExp.escape(phrase)}(?![\\w-])').allMatches(text);

void _checkAvoidWords(Map<String, String> en) {
  final glossary = _readGlossaries();
  for (final MapEntry(:key, :value) in en.entries) {
    if (key.startsWith('@')) continue;
    final text = value.toLowerCase();
    // A glossary term may contain an avoided word ("Gross Profit" holds
    // "profit"); a match inside a term is the term, not the word.
    final termSpans = [
      for (final term in glossary.terms) ..._wholeWords(term, text),
    ];
    bool insideTerm(Match match) => termSpans.any(
      (span) => span.start <= match.start && match.end <= span.end,
    );
    for (final MapEntry(key: word, value: term) in glossary.avoid.entries) {
      if (_allowed[key] == word) continue;
      if (_wholeWords(word, text).any((match) => !insideTerm(match))) {
        _problems.add(
          '$_arbDir/app_en.arb: "$key" says "$word"; the glossary says '
          '"$term" (or allow it in tool/check_strings.dart with a reason)',
        );
      }
    }
  }
}

void _checkDropdowns() {
  final dartFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
  for (final file in dartFiles) {
    final source = file.readAsStringSync();
    for (final match in RegExp(
      r'DropdownButtonFormField<[^(]*>\(',
    ).allMatches(source)) {
      final arguments = _argumentsFrom(source, match.end);
      if (!RegExp(r'\bisExpanded:\s*true\b').hasMatch(arguments)) {
        final line = '\n'.allMatches(source.substring(0, match.start)).length;
        _problems.add(
          '${file.path}:${line + 1}: DropdownButtonFormField without '
          'isExpanded: true (a long option overflows the screen)',
        );
      }
    }
  }
}

/// The text of a call's arguments, from just after its `(` to the matching `)`.
String _argumentsFrom(String source, int start) {
  var depth = 1;
  for (var i = start; i < source.length; i++) {
    if (source[i] == '(') depth++;
    if (source[i] == ')' && --depth == 0) return source.substring(start, i);
  }
  return source.substring(start);
}
