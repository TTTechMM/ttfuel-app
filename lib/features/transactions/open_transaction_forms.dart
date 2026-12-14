import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Counts the record screens that are open, in any tab: a tab left behind
/// keeps its half-entered transaction, which reloading the Web App would lose.
class OpenTransactionForms {
  int _count = 0;

  bool get any => _count > 0;

  void opened() => _count++;
  void closed() => _count--;
}

final openTransactionFormsProvider = Provider<OpenTransactionForms>(
  (ref) => OpenTransactionForms(),
);
