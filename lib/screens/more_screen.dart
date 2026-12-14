import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_translations.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import 'auth_screen.dart';
import 'inbox_screen.dart';
import 'seller_portal_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(state.t('navMore'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: state.isSignedIn
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.userProfile?.displayName ??
                              state.firebaseUser?.displayName ??
                              'Affin Member',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.firebaseUser?.email ?? '',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AffinColors.darkMuted
                                : AffinColors.lightMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Role: ${(state.userProfile?.role ?? 'customer').toUpperCase()}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AffinColors.darkEmerald
                                : AffinColors.emerald,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: state.signOut,
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: Text(state.t('signOut')),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer & Seller Account',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sign in to chat directly with shop owners, place orders, or publish your verified shop profile.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AffinColors.darkMuted
                                : AffinColors.lightMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AuthScreen(),
                              ),
                            );
                          },
                          child: Text(state.t('signInRegister')),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline_rounded),
                  title: Text(state.t('messagesInbox')),
                  subtitle: const Text('Direct conversations with Hawassa shops'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const InboxScreen()),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: Text(state.t('sellerPortal')),
                  subtitle: const Text(
                    'Create & manage your Shop Profile without listing products',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SellerPortalScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    isDark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                  ),
                  title: Text(state.t('themeMode')),
                  subtitle: Text(
                    isDark ? state.t('darkTheme') : state.t('lightTheme'),
                  ),
                  value: isDark,
                  onChanged: (_) => state.toggleTheme(),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.t('language'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kLanguageOptions
                            .map(
                              (opt) => ChoiceChip(
                                label: Text('${opt.shortLabel} · ${opt.label}'),
                                selected: state.language == opt.code,
                                onSelected: (_) => state.setLanguage(opt.code),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
