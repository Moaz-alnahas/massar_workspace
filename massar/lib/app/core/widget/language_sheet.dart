import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_event.dart';
import 'package:massar/app/core/settings/settings_state.dart';

/// Bottom sheet to pick the app language. The choice is applied at once and
/// remembered (see [SettingsBloc]).
Future<void> showLanguageSheet(BuildContext context) {
  final settings = context.read<SettingsBloc>();

  return showModalBottomSheet<void>(
    context: context,
    // The theme makes bottom sheets transparent, so the sheet paints itself.
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => BlocProvider<SettingsBloc>.value(
      value: settings,
      child: const _LanguageSheet(),
    ),
  );
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    // A Material (not a coloured Container) so the rows' tap ripple shows.
    return Material(
      color: colors.card,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.h)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, state) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.s.chooseLanguage,
                    style: TextStyle(
                      color: colors.onCard,
                      fontSize: 18.h,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  for (final code in AppLanguage.supported)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () {
                        context
                            .read<SettingsBloc>()
                            .add(LanguageChangedEvent(code));
                        Navigator.pop(context);
                      },
                      title: Text(
                        AppLanguage.nativeName(code),
                        style: TextStyle(color: colors.onCard, fontSize: 16.h),
                      ),
                      trailing: state.languageCode == code
                          ? Icon(Icons.check_rounded, color: colors.onCard)
                          : null,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
