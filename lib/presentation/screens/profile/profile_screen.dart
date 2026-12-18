import 'package:hisabwalla/app/routes/route_names.dart';
import 'package:hisabwalla/app/themes/app_colors.dart';
import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/core/constants/app_constants.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:hisabwalla/core/utils/extensions/string_extension.dart';
import 'package:hisabwalla/domain/entities/auth_session_entity.dart';
import 'package:hisabwalla/domain/entities/user_entity.dart';
import 'package:hisabwalla/presentation/blocs/auth/auth_bloc.dart';
import 'package:hisabwalla/presentation/blocs/profile/profile_bloc.dart';
import 'package:hisabwalla/presentation/blocs/theme/theme_bloc.dart';
import 'package:hisabwalla/presentation/screens/profile/widgets/appearance_sheet.dart';
import 'package:hisabwalla/presentation/screens/profile/widgets/profile_loading_view.dart';
import 'package:hisabwalla/presentation/widgets/error_views/branded_error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<ProfileBloc, ProfileState>(
          listener: (BuildContext context, ProfileState state) {
            if (state is ProfileFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            }
          },
        ),
        BlocListener<AuthBloc, AuthState>(
          listener: (BuildContext context, AuthState state) {
            if (state is AuthSuccess &&
                state.session.status == AuthStatus.unauthenticated) {
              context.go(RouteNames.login);
            }
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(title: const Text('Profile & Settings')),
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (BuildContext context, ProfileState state) {
            return switch (state) {
              ProfileLoading() => const ProfileLoadingView(),
              ProfileFailure() => BrandedErrorView(
                  message: state.message,
                  onRetry: () =>
                      context.read<ProfileBloc>().add(const ProfileStarted()),
                ),
              ProfileSuccess() => _ProfileContent(state: state),
              _ => const SizedBox.shrink(),
            };
          },
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({required this.state});

  final ProfileSuccess state;

  @override
  Widget build(BuildContext context) {
    final UserEntity user = state.user;
    return ListView(
      padding: const EdgeInsets.all(AppDimensions.pagePadding),
      children: <Widget>[
        _ProfileCard(user: user),
        const SizedBox(height: AppDimensions.spaceLG),
        const _SectionLabel(label: 'Business'),
        _SettingsGroup(
          items: <Widget>[
            _SettingsTile(
              icon: Icons.store_outlined,
              label: 'My Business',
              subtitle: (user.businessName?.isNotEmpty ?? false)
                  ? user.businessName
                  : 'View business details',
              onTap: () => _showBusinessSheet(context, user),
            ),
            _SettingsTile(
              icon: Icons.inventory_2_outlined,
              label: 'Inventory',
              subtitle: 'Manage your products & stock',
              onTap: () => context.push(RouteNames.inventory),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        const _SectionLabel(label: 'App'),
        _SettingsGroup(
          items: <Widget>[
            const _AppearanceTile(),
            _SettingsTile(
              icon: Icons.notifications_outlined,
              label: 'Notifications',
              subtitle: 'View all your alerts',
              onTap: () => context.push(RouteNames.notifications),
            ),
            _SettingsTile(
              icon: Icons.alarm_outlined,
              label: 'Payment Reminders',
              subtitle: 'Send reminders to customers',
              onTap: () => context.push(RouteNames.reminders),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        const _SectionLabel(label: 'Support'),
        _SettingsGroup(
          items: <Widget>[
            _SettingsTile(
              icon: Icons.help_outline,
              label: 'Help & Support',
              subtitle: 'FAQs and contact us',
              onTap: () => _showContactDialog(context),
            ),
            _SettingsTile(
              icon: Icons.share_outlined,
              label: 'Share App',
              subtitle: 'Refer Hisabwalla to friends',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sharing coming soon!')),
                );
              },
            ),
            _SettingsTile(
              icon: Icons.star_rate_outlined,
              label: 'Rate Us',
              subtitle: 'Love the app? Rate us on the store',
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy Policy',
              subtitle: 'How we handle your data',
              onTap: () => _launchPrivacyPolicy(context),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text(
              'Logout',
              style: TextStyle(color: AppColors.error),
            ),
            onTap: () => _confirmLogout(context),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceLG),
      ],
    );
  }

  Future<void> _launchPrivacyPolicy(BuildContext context) async {
    final Uri url = Uri.parse('${AppConstants.baseUrl}/privacy-policy');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Privacy Policy.')),
        );
      }
    }
  }

  void _showBusinessSheet(BuildContext context, UserEntity user) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BusinessDetailsSheet(user: user),
    );
  }

  void _showContactDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Help & Support'),
        content: const Text('For help, contact us at:\nsupport@hisabwalla.com'),
        actions: <TextButton>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Business details bottom sheet ────────────────────────────────────────────

class _BusinessDetailsSheet extends StatelessWidget {
  const _BusinessDetailsSheet({required this.user});

  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final String shopLabel = _shopTypeLabel(user.shopType);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.pagePadding,
        AppDimensions.spaceLG,
        AppDimensions.pagePadding,
        MediaQuery.of(context).viewInsets.bottom + AppDimensions.spaceLG,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header
          Row(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: context.palette.primarySoft,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                ),
                child: Icon(
                  Icons.store,
                  color: context.palette.onPrimarySoft,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user.businessName?.isNotEmpty == true
                          ? user.businessName!
                          : 'My Business',
                      style: context.textStyles.headline,
                    ),
                    if (shopLabel.isNotEmpty)
                      Text(shopLabel, style: context.textStyles.bodyMuted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceLG),
          const Divider(),
          const SizedBox(height: AppDimensions.spaceMD),
          // Detail rows
          _DetailRow(
            icon: Icons.person_outline,
            label: 'Owner',
            value: user.name.isNotEmpty ? user.name : '—',
          ),
          if (user.phone?.isNotEmpty == true)
            _DetailRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: user.phone!,
            ),
          if (user.email.isNotEmpty)
            _DetailRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: user.email,
            ),
          if (user.businessLocation?.isNotEmpty == true)
            _DetailRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: user.businessLocation!,
            ),
          _DetailRow(
            icon: Icons.chat_outlined,
            label: 'WhatsApp Reminders',
            value: user.whatsappRemindersEnabled ? 'Enabled' : 'Disabled',
            valueColor: user.whatsappRemindersEnabled
                ? AppColors.success
                : context.palette.textMuted,
          ),
          const SizedBox(height: AppDimensions.spaceMD),
        ],
      ),
    );
  }

  String _shopTypeLabel(String? shopType) {
    if (shopType == null || shopType.isEmpty) return '';
    return switch (shopType.toLowerCase()) {
      'general' => 'General Store',
      'grocery' => 'Grocery Shop',
      'pharmacy' => 'Pharmacy',
      'electronics' => 'Electronics',
      'clothing' => 'Clothing Store',
      'hardware' => 'Hardware Shop',
      'restaurant' => 'Restaurant',
      _ => shopType[0].toUpperCase() + shopType.substring(1),
    };
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMD),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: context.palette.textMuted),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: context.textStyles.bodyMuted),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: context.textStyles.body.copyWith(color: valueColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Appearance ───────────────────────────────────────────────────────────────

class _AppearanceTile extends StatelessWidget {
  const _AppearanceTile();

  @override
  Widget build(BuildContext context) {
    final ThemeMode mode =
        context.select((ThemeBloc bloc) => bloc.state.themeMode);
    return _SettingsTile(
      icon: context.isDarkMode
          ? Icons.dark_mode_outlined
          : Icons.light_mode_outlined,
      label: 'Appearance',
      subtitle: themeModeLabel(mode),
      onTap: () => showAppearanceSheet(context),
    );
  }
}

// ── Shared layout widgets ────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});

  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Row(
          children: <Widget>[
            Container(
              width: AppDimensions.avatarLG,
              height: AppDimensions.avatarLG,
              decoration: BoxDecoration(
                color: context.palette.primarySoft,
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusFull),
              ),
              child: Center(
                child: Text(
                  user.name.initials,
                  style: context.textStyles.headline.copyWith(
                    color: context.palette.onPrimarySoft,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spaceLG),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(user.name, style: context.textStyles.headline),
                  if (user.phone?.isNotEmpty == true) ...<Widget>[
                    const SizedBox(height: AppDimensions.spaceXS),
                    Text(user.phone!, style: context.textStyles.bodyMuted),
                  ] else if (user.email.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppDimensions.spaceXS),
                    Text(user.email, style: context.textStyles.bodyMuted),
                  ],
                  if (user.businessName?.isNotEmpty == true) ...<Widget>[
                    const SizedBox(height: AppDimensions.spaceXS),
                    Text(user.businessName!, style: context.textStyles.bodyMuted),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppDimensions.spaceXS,
        bottom: AppDimensions.spaceXS,
      ),
      child: Text(
        label.toUpperCase(),
        style: context.textStyles.bodyMuted.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.items});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: <Widget>[
          for (int i = 0; i < items.length; i++) ...<Widget>[
            items[i],
            if (i < items.length - 1)
              const Divider(height: 1, indent: 56),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: context.colors.primary),
      title: Text(label),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}
