import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../../core/localization/language_cubit.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/presentation/login_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import 'addresses_screen.dart';
import 'edit_profile_screen.dart';
import 'wallet_visa_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final theme = Theme.of(context);
    final currentLang = context.watch<LanguageCubit>().state;

    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    ImageProvider? avatarImg;
    if (user?.avatar != null && user!.avatar!.isNotEmpty) {
      if (user.avatar!.startsWith('data:')) {
        try {
          final uriData = UriData.parse(user.avatar!);
          avatarImg = MemoryImage(uriData.contentAsBytes());
        } catch (_) {}
      } else {
        avatarImg = NetworkImage(user.avatar!);
      }
    }

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(L10n.t(context, 'my_profile'), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              if (user != null) ...[
                Column(
                  children: [
                    GestureDetector(
                      onTap: () => open(const EditProfileScreen()),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF39A85A), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 46,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          backgroundImage: avatarImg,
                          child: (avatarImg == null)
                              ? Text(
                                  user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    color: theme.colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline_rounded, color: Color(0xFF143D2B)),
                        title: Text(L10n.t(context, 'profile'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () => open(const EditProfileScreen()),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined, color: Color(0xFF143D2B)),
                        title: Text(L10n.t(context, 'orders'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () => open(const OrdersScreen()),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.location_on_outlined, color: Color(0xFF143D2B)),
                        title: Text(L10n.t(context, 'addresses'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () => open(const AddressesScreen()),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF143D2B)),
                        title: const Text('កាបូបប្រាក់ខ្ញុំ (My Wallet)', style: TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () => open(const WalletVisaScreen()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 8),
                  child: Text(L10n.t(context, 'settings'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13)),
                ),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.translate_rounded, color: Color(0xFF143D2B)),
                        title: Text(L10n.t(context, 'language'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: currentLang == AppLang.khmer ? Colors.red.shade800 : Colors.blue.shade800,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(currentLang == AppLang.khmer ? 'KH' : 'EN', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 6),
                            Text(currentLang == AppLang.khmer ? 'Khmer' : 'English', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
                          ],
                        ),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                            ),
                            builder: (ctx) => Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Select Language / ជ្រើសរើសភាសា', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  const SizedBox(height: 16),
                                  ListTile(
                                    leading: const Text('🇰🇭', style: TextStyle(fontSize: 24)),
                                    title: const Text('ភាសាខ្មែរ (Khmer)'),
                                    trailing: context.read<LanguageCubit>().state == AppLang.khmer ? const Icon(Icons.check, color: Color(0xFF39A85A)) : null,
                                    onTap: () {
                                      context.read<LanguageCubit>().setLang(AppLang.khmer);
                                      Navigator.pop(ctx);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Text('🇬🇧', style: TextStyle(fontSize: 24)),
                                    title: const Text('English'),
                                    trailing: context.read<LanguageCubit>().state == AppLang.english ? const Icon(Icons.check, color: Color(0xFF39A85A)) : null,
                                    onTap: () {
                                      context.read<LanguageCubit>().setLang(AppLang.english);
                                      Navigator.pop(ctx);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.security_rounded, color: Color(0xFF143D2B)),
                        title: Text(L10n.t(context, 'security'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(L10n.t(context, 'active'), style: const TextStyle(color: Color(0xFF39A85A), fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
                          ],
                        ),
                        onTap: () => showSnack(context, 'Account Password Protection Active'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.cloud_outlined, color: Color(0xFF143D2B)),
                        title: Text(L10n.t(context, 'version'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Text('1.1.15', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Color(0xFFB42318)),
                    title: Text(L10n.t(context, 'signout'), style: const TextStyle(color: Color(0xFFB42318), fontWeight: FontWeight.bold)),
                    onTap: () async {
                      final ok = await confirmDialog(context, title: 'Sign out?', message: 'You will need to log in again.', confirm: 'Sign out');
                      if (ok && context.mounted) context.read<AuthBloc>().add(const AuthLogoutRequested());
                    },
                  ),
                ),
              ] else ...[
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: const BoxDecoration(
                            color: Color(0xFFDCF2E3),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.account_circle_outlined, size: 48, color: Color(0xFF143D2B)),
                        ),
                        const SizedBox(height: 16),
                        Text('Welcome to VM24 Online Mart', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('Sign in to track your orders and manage saved addresses.',
                            textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: () => open(const LoginScreen()),
                          icon: const Icon(Icons.login),
                          label: const Text('Sign In / Register'),
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
