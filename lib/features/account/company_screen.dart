import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../widgets/failure_view.dart';

/// The owner's company, as `GET /company` returns it.
class Company {
  const Company({required this.name});

  factory Company.fromJson(Object? json) =>
      Company(name: (json as Map<String, Object?>)['name'] as String);

  final String name;
}

/// Loaded fresh each time the screen opens (ADR-0001).
final companyProvider = FutureProvider.autoDispose<Company>(
  (ref) =>
      ref.read(apiClientProvider).get('/company', decode: Company.fromJson),
);

/// The owner's company: view and rename it.
class CompanyScreen extends ConsumerWidget {
  const CompanyScreen({super.key});

  /// The route's path under the More tab.
  static const path = 'company';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final company = ref.watch(companyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.company)),
      body: switch (company) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(companyProvider.future),
          child: _CompanyForm(key: ValueKey(value.name), company: value),
        ),
        AsyncError(:final error) => FailureView(
          error: error,
          onRetry: () => ref.invalidate(companyProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _CompanyForm extends ConsumerStatefulWidget {
  const _CompanyForm({super.key, required this.company});

  final Company company;

  @override
  ConsumerState<_CompanyForm> createState() => _CompanyFormState();
}

class _CompanyFormState extends ConsumerState<_CompanyForm> {
  late final _name = TextEditingController(text: widget.company.name);
  Rejected? _rejected;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      await ref.read(apiClientProvider).patch('/company', {
        'name': _name.text,
      }, decode: Company.fromJson);
      messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
    } on Rejected catch (rejected) {
      if (mounted) setState(() => _rejected = rejected);
      if (rejected.errors.isEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(failureMessage(l10n, rejected))),
        );
      }
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(
            labelText: l10n.companyName,
            errorText: _rejected?.errorFor('name'),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
