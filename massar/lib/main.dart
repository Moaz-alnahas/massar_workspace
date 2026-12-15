import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/config/app_config.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/bloc_observer.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_state.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_bloc.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_event.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/bloc/home_page_event.dart';
import 'package:massar/app/core/route/app_routes.dart';
import 'package:massar/app/core/route/routes_generator.dart';
import 'package:massar/app/core/widget/app_frame.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The Google Maps key for the route (from android/local.properties or
  // ios/Flutter/Keys.xcconfig), read before the services are built.
  await AppConfig.load();
  await setupLocator();
  // Read the saved language and mode first so the very first frame is already
  // in the right language and colours (no flash of the defaults).
  final settings = await SettingsState.load();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));

  if (kDebugMode) Bloc.observer = MyBlocObserver();
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AppBloc(locator<AuthRepository>())..add(OnstatedApp()),
        ),
        BlocProvider(create: (_) => SettingsBloc(initial: settings)),
        // Home's data lives here so it survives switching tabs.
        BlocProvider<HomePageBloc>(
          create: (_) => locator<HomePageBloc>()..add(const LoadOffersEvent()),
        ),
        BlocProvider<FavoritesBloc>.value(value: locator<FavoritesBloc>()),
      ],
      // Load the user's favorites once they are signed in, and forget them
      // on logout, so every heart shows the right state.
      child: BlocListener<AppBloc, AppState>(
        listener: (context, state) {
          final favorites = context.read<FavoritesBloc>();
          if (state is IsLoggedIn) {
            favorites.add(const FavoritesRequested());
          } else if (state is IsNotLoggedIn) {
            favorites.add(const FavoritesCleared());
          }
        },
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, settings) {
            return MaterialApp(
              theme: getApplicationTheme(brightness: Brightness.light),
              darkTheme: getApplicationTheme(brightness: Brightness.dark),
              themeMode: settings.themeMode,
              locale: settings.locale,
              supportedLocales: [
                for (final code in AppLanguage.supported) Locale(code),
              ],
              localizationsDelegates: const [
                AppStrings.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              // Status-bar icons must contrast with the page in both modes.
              builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
                value: settings.isDark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
                child: AppFrame(child: child!),
              ),
              debugShowCheckedModeBanner: false,
              navigatorKey: appNavigatorKey,
              onGenerateRoute: RouteGenerator.getRoute,
              initialRoute: Routes.splashRoute,
            );
          },
        );
      },
    );
  }
}
