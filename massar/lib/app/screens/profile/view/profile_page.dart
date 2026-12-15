import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_event.dart';
import 'package:massar/app/core/settings/settings_state.dart';
import 'package:massar/app/screens/change_password/view/change_password_screen.dart';
import 'package:massar/app/screens/delete_account/view/delete_account_screen.dart';
import 'package:massar/app/screens/edit_profile/view/edit_profile_screen.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/bloc/profile_event.dart';
import 'package:massar/app/screens/profile/bloc/profile_state.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/screens/profile_photo/widget/editable_avatar.dart';
import 'package:massar/app/core/widget/language_sheet.dart';
import 'package:massar/app/core/widget/login_btn.dart';
import 'package:massar/app/core/widget/app_switch.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProfileBloc>(
      create: (_) => locator<ProfileBloc>()..add(const ProfileLoadedEvent()),
      // This page stays alive under the login screens: when someone signs in
      // (or up) its copy of the user is stale, so read the saved one again.
      child: Builder(
        builder: (context) => BlocListener<AppBloc, AppState>(
          listenWhen: (previous, current) =>
              current is IsLoggedIn && previous is! IsLoggedIn,
          listener: (context, state) =>
              context.read<ProfileBloc>().add(const ProfileLoadedEvent()),
          child: const ProfileView(),
        ),
      ),
    );
  }
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _editName(BuildContext context) async {
    final profile = context.read<ProfileBloc>();
    final changed = await Navigator.of(context).push(
      CurtainSlideRoute(
        page: EditProfileScreen(initialName: profile.state.editableName),
      ),
    );

    if (changed == true) profile.add(const ProfileLoadedEvent());
  }

  void _deleteAccount(BuildContext context) {
    Navigator.of(context)
        .push(CurtainSlideRoute(page: const DeleteAccountScreen()));
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: context.s.appName,
      applicationIcon: Image.asset('assets/images/logo.png', width: 48),
      children: [
        Text(context.s.aboutText),
        const SizedBox(height: 12),
        Text(
          context.s.placesDataAttribution,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  void _changePassword(BuildContext context) {
    Navigator.of(context)
        .push(CurtainSlideRoute(page: const ChangePasswordScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      body: Center(
        child: BlocBuilder<AppBloc, AppState>(
          builder: (context, state) {
            if (state is IsLoggedIn) {
              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    height: 300.h,
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(30.h),
                        bottomRight: Radius.circular(30.h),
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          BlocBuilder<ProfileBloc, ProfileState>(
                            builder: (context, profile) => Column(
                              children: [
                                // The user's own photo; without one (or while
                                // it loads) their initial, never a stock
                                // photo of a stranger. Tap to change it.
                                EditableAvatar(
                                  photo: profile.imageUrl,
                                  initial: profile.initial,
                                  radius: 50,
                                  color: colors.onCard,
                                ),
                                SizedBox(height: AppSpacing.xxl),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                  ),
                                  child: Text(
                                    profile.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: colors.onCard, fontSize: 20.h),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                      children: [
                        _MenuRow(
                          icon: Icons.edit_outlined,
                          title: context.s.editProfile,
                          subtitle: context.s.editProfileSub,
                          onTap: () => _editName(context),
                        ),
                        const LanguageRow(),
                        const ThemeRow(),
                        _MenuRow(
                          icon: Icons.lock_outline_rounded,
                          title: context.s.changePassword,
                          subtitle: context.s.changePasswordSub,
                          onTap: () => _changePassword(context),
                        ),
                        _MenuRow(
                          icon: Icons.info_outline_rounded,
                          title: context.s.about,
                          subtitle: context.s.aboutSub,
                          onTap: () => _showAbout(context),
                        ),
                        _MenuRow(
                          icon: Icons.delete_forever_outlined,
                          title: context.s.deleteAccount,
                          subtitle: context.s.deleteAccountSub,
                          color: colors.error,
                          onTap: () => _deleteAccount(context),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        context.read<AppBloc>().add(LogoutRequested()),
                    icon: Icon(Icons.logout_rounded, color: colors.muted),
                    label: Text(
                      context.s.logout,
                      style: TextStyle(color: colors.onScreen),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xs),
                ],
              );
            }
            // بدون تسجيل دخول: language and appearance still work for guests.
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Icon(Icons.person_outline_rounded,
                    size: 48, color: colors.muted),
                Padding(
                  padding: AppSpacing.screenH,
                  child: Text(
                    context.s.loginToViewProfile,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onScreen),
                  ),
                ),
                const LoginBtn(),
                SizedBox(height: AppSpacing.lg),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Column(
                    children: const [
                      LanguageRow(),
                      ThemeRow(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// "Change Language": shows the current language, opens the picker.
class LanguageRow extends StatelessWidget {
  const LanguageRow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settings) => _MenuRow(
        icon: Icons.language_rounded,
        title: context.s.changeLanguage,
        subtitle: context.s.languageSub,
        value: AppLanguage.nativeName(settings.languageCode),
        onTap: () => showLanguageSheet(context),
      ),
    );
  }
}

/// Light / dark switch.
class ThemeRow extends StatelessWidget {
  const ThemeRow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settings) => _MenuRow(
        icon: settings.isDark
            ? Icons.dark_mode_outlined
            : Icons.light_mode_outlined,
        title: context.s.darkMode,
        subtitle: context.s.darkModeSub,
        trailing: AppSwitch(
          value: settings.isDark,
          semanticLabel: context.s.darkMode,
          onChanged: (dark) => context.read<SettingsBloc>().add(
                ThemeModeChangedEvent(dark ? ThemeMode.dark : ThemeMode.light),
              ),
        ),
        onTap: () => context.read<SettingsBloc>().add(
              ThemeModeChangedEvent(
                  settings.isDark ? ThemeMode.light : ThemeMode.dark),
            ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;

  /// One short line under the title saying what the row does.
  final String? subtitle;

  /// Shown before the arrow, e.g. the current language.
  final String? value;

  /// Replaces the arrow (the switch of the theme row).
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Tints the icon and the title (the red "Delete account" row).
  final Color? color;

  const _MenuRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
        constraints: BoxConstraints(minHeight: 56.h),
        child: Row(
          children: [
            Icon(icon, color: color ?? colors.muted),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color ?? colors.onScreen,
                      fontSize: 15.h,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Text(
                        subtitle!,
                        style: TextStyle(color: colors.muted, fontSize: 12.h),
                      ),
                    ),
                ],
              ),
            ),
            if (value != null)
              Padding(
                padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
                child: Text(value!, style: TextStyle(color: colors.muted)),
              ),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: colors.muted,
                  size: 18.h,
                ),
          ],
        ),
      ),
    );
  }
}
