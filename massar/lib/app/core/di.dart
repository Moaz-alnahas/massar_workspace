import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/network/network.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/presentation/pages/home_page/bloc/home_page_bloc.dart';
import 'package:massar/app/presentation/pages/home_page/core/offers_repo.dart';
import 'package:massar/app/presentation/pages/home_page/core/offers_service.dart';

final GetIt locator = GetIt.instance;
Future<void> setupLocator() async {
  locator.registerLazySingleton<SecureStorage>(() => SecureStorage());
  final dio = Dio(
    BaseOptions(
      baseUrl: getBaseUrl(),
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json"
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        print("🚀 REQUEST START");
        print("🌍 URL => ${options.baseUrl}${options.path}");
        print("📦 DATA => ${options.data}");
        print("🔐 AUTH => ${options.extra["requiresAuth"]}");

        final requiresAuth = options.extra["requiresAuth"] == true;

        if (requiresAuth) {
          final token = await secureStorage.getToken();

          print("🎫 TOKEN => $token");

          if (token != null && token.isNotEmpty) {
            options.headers["Authorization"] = "Bearer $token";
          }
        }

        print("📨 HEADERS => ${options.headers}");

        return handler.next(options);
      },
      onResponse: (response, handler) {
        print("✅ RESPONSE RECEIVED");
        print("📦 RESPONSE => ${response.data}");

        return handler.next(response);
      },
      onError: (e, handler) {
        print("💥 INTERCEPTOR ERROR");
        print("💥 TYPE => ${e.type}");
        print("💥 MESSAGE => ${e.message}");
        print("💥 RESPONSE => ${e.response?.data}");

        return handler.next(e);
      },
    ),
  );
  locator.registerLazySingleton<Dio>(() => dio);
  locator.registerLazySingleton<DioService>(() => DioService(locator<Dio>()));
  locator.registerLazySingleton<InternetConnectionChecker>(
    () => InternetConnectionChecker(),
  );

  locator.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(locator()),
  );
  //Offers bloc
  locator.registerLazySingleton<OfferService>(
      () => OfferService(locator<DioService>()));
  locator.registerLazySingleton<OfferRepository>(
      () => OfferRepository(service: locator<OfferService>()));
  locator.registerFactory<HomePageBloc>(
      () => HomePageBloc(repository: locator<OfferRepository>()));

  //Auth
  locator.registerLazySingleton<AuthService>(
      () => AuthService(locator<DioService>()));
  locator.registerLazySingleton<AuthRepository>(
      () => AuthRepository(service: locator<AuthService>()));
}
