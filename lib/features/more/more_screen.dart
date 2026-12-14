import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../account/change_password_screen.dart';
import '../account/company_screen.dart';
import '../account/profile_screen.dart';
import '../app_version/version_footer.dart';
import '../language/language_screen.dart';
import '../users/users_screen.dart';
import '../../language.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = ref.watch(sessionProvider).value;
    final language = ref.watch(currentLanguageProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMore)),
      body: ListView(
        children: [
          if (user != null)
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: Text(user.name),
              subtitle: Text(l10n.roleLabel(user.role)),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: Text(l10n.users),
            onTap: () => context.go('/more/${UsersScreen.path}'),
          ),
          if (user != null && user.role.canManageCompany)
            ListTile(
              leading: const Icon(Icons.business_outlined),
              title: Text(l10n.company),
              onTap: () => context.go('/more/${CompanyScreen.path}'),
            ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(l10n.profile),
            onTap: () => context.go('/more/${ProfileScreen.path}'),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(l10n.changePassword),
            onTap: () => context.go('/more/${ChangePasswordScreen.path}'),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.language),
            subtitle: Text(language.nativeName),
            onTap: () => context.go('/more/${LanguageScreen.path}'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(l10n.signOut),
            onTap: () => ref.read(sessionProvider.notifier).signOut(),
          ),
          const VersionFooter(),
        ],
      ),
    );
  }
}
