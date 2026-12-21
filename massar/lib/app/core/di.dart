import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/auth/google_sign_in_client.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/catalog/catalog_dio_service.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/api_interceptor.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/network/network.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_bloc.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_bloc.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_bloc.dart';
import 'package:massar/app/screens/favorites/core/favorites_repository.dart';
import 'package:massar/app/screens/favorites/core/favorites_service.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_bloc.dart';
import 'package:massar/app/screens/otp/bloc/otp_bloc.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_bloc.dart';
import 'package:massar/app/screens/city/bloc/cities_bloc.dart';
import 'package:massar/app/screens/city/core/cities_rep.dart';
import 'package:massar/app/screens/city/core/cities_service.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_bloc.dart';
import 'package:massar/app/screens/city_places/core/city_places_repository.dart';
import 'package:massar/app/screens/city_places/core/city_places_service.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/core/home_page_repo.dart';
import 'package:massar/app/screens/home/core/home_page_service.dart';
import 'package:massar/app/screens/search/bloc/search_bloc.dart';
import 'package:massar/app/screens/search/core/search_repo.dart';
import 'package:massar/app/screens/search/core/search_service.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_bloc.dart';
import 'package:massar/app/screens/place_details/core/place_details_repository.dart';
import 'package:massar/app/screens/place_details/core/place_details_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:massar/app/core/config/app_config.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_bloc.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_bloc.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_repository.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_service.dart';
import 'package:massar/app/screens/map_route/core/directions_service.dart';
import 'package:massar/app/screens/map_route/core/location_service.dart';
import 'package:massar/app/screens/map_route/core/map_route_repository.dart';

final GetIt locator = GetIt.instance;
Future<void> setupLocator() async {
  locator.registerLazySingleton<SecureStorage>(() => SecureStorage());
  locator.registerLazySingleton<PhotoPicker>(() => ImagePickerPhotoPicker());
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

  dio.interceptors.add(ApiInterceptor());
  locator.registerLazySingleton<Dio>(() => dio);
  locator.registerLazySingleton<DioService>(() => AppConfig.useBundledCatalog
      ? CatalogDioService(locator<Dio>())
      : DioService(locator<Dio>()));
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
      () => HomePageBloc(offerRepository: locator<OfferRepository>()));

  //Auth
  locator.registerLazySingleton<AuthService>(
      () => AuthService(locator<DioService>()));
  locator.registerLazySingleton<AuthRepository>(
      () => AuthRepository(service: locator<AuthService>()));
  locator.registerFactory<LoginBloc>(
      () => LoginBloc(authRepository: locator<AuthRepository>()));
  locator.registerLazySingleton<GoogleSignInClient>(() => GoogleSignInClient());
  locator.registerFactory<GoogleSignInBloc>(() => GoogleSignInBloc(
      authRepository: locator<AuthRepository>(),
      google: locator<GoogleSignInClient>()));
  locator.registerFactory<SignUpBloc>(
      () => SignUpBloc(authRepository: locator<AuthRepository>()));
  // The code screen is created for one phone number: locator<OtpBloc>(param1: phone)
  locator.registerFactoryParam<OtpBloc, String, void>((phone, _) =>
      OtpBloc(authRepository: locator<AuthRepository>(), phone: phone));

  // profile: edit name, change password, the Profile tab header
  locator.registerFactory<EditProfileBloc>(() => EditProfileBloc(
      authRepository: locator<AuthRepository>(),
      photoPicker: locator<PhotoPicker>()));
  locator.registerFactory<DeleteAccountBloc>(
      () => DeleteAccountBloc(authRepository: locator<AuthRepository>()));
  locator.registerFactory<ChangePasswordBloc>(
      () => ChangePasswordBloc(authRepository: locator<AuthRepository>()));
  locator.registerFactory<ProfileBloc>(() => ProfileBloc());
  locator.registerFactory<ProfilePhotoBloc>(() => ProfilePhotoBloc(
      authRepository: locator<AuthRepository>(),
      photoPicker: locator<PhotoPicker>()));

  // cities bloc
  locator.registerLazySingleton<CitiesService>(
      () => CitiesService(locator<DioService>()));
  locator.registerLazySingleton<CitiesRepository>(
      () => CitiesRepository(service: locator<CitiesService>()));
  locator.registerFactory<CitiesBloc>(
      () => CitiesBloc(citiesRepository: locator<CitiesRepository>()));

  // search bloc
  locator.registerLazySingleton<SearchService>(
      () => SearchService(locator<DioService>()));
  locator.registerLazySingleton<SearchRepository>(
      () => SearchRepository(service: locator<SearchService>()));
  locator.registerFactory<SearchBloc>(
      () => SearchBloc(searchRepository: locator<SearchRepository>()));
  // place details: one bloc per opened place, locator<PlaceDetailsBloc>(param1: id)
  locator.registerLazySingleton<PlaceDetailsService>(
      () => PlaceDetailsService(locator<DioService>()));
  locator.registerLazySingleton<PlaceDetailsRepository>(
      () => PlaceDetailsRepository(service: locator<PlaceDetailsService>()));
  locator.registerFactoryParam<PlaceDetailsBloc, int, void>((placeId, _) =>
      PlaceDetailsBloc(
          repository: locator<PlaceDetailsRepository>(), placeId: placeId));

  // Route to a place: locator<MapRouteBloc>(param1: destination, param2: languageCode).
  // Without a Maps key (see AppConfig) there is no directions service and
  // the map draws a straight line.
  locator.registerLazySingleton<LocationService>(
      () => GeolocatorLocationService());
  locator.registerLazySingleton<MapRouteRepository>(() => MapRouteRepository(
      service: AppConfig.hasGoogleMapsApiKey
          ? DirectionsService(
              apiKey: AppConfig.googleMapsApiKey,
              appHeaders: AppConfig.googleMapsRequestHeaders,
            )
          : null));
  locator.registerFactoryParam<MapRouteBloc, LatLng, String>(
      (destination, languageCode) => MapRouteBloc(
            destination: destination,
            locationService: locator<LocationService>(),
            repository: locator<MapRouteRepository>(),
            languageCode: languageCode,
          ));

  // A city's places: locator<CityPlacesBloc>(param1: provinceId)
  locator.registerLazySingleton<CityPlacesService>(
      () => CityPlacesService(locator<DioService>()));
  locator.registerLazySingleton<CityPlacesRepository>(
      () => CityPlacesRepository(service: locator<CityPlacesService>()));
  locator.registerFactoryParam<CityPlacesBloc, int, void>(
      (provinceId, _) => CityPlacesBloc(
            repository: locator<CityPlacesRepository>(),
            provinceId: provinceId,
          ));

  // Stars on a place: locator<PlaceRatingBloc>(param1: placeId)
  locator.registerLazySingleton<PlaceRatingService>(
      () => PlaceRatingService(locator<DioService>()));
  locator.registerLazySingleton<PlaceRatingRepository>(
      () => PlaceRatingRepository(service: locator<PlaceRatingService>()));
  locator.registerFactoryParam<PlaceRatingBloc, int, void>((placeId, _) =>
      PlaceRatingBloc(
          repository: locator<PlaceRatingRepository>(), placeId: placeId));

  // Favorites: one app-wide bloc (provided in main.dart), so the heart on a
  // place and the Favorites tab always agree.
  locator.registerLazySingleton<FavoritesService>(
      () => FavoritesService(locator<DioService>()));
  locator.registerLazySingleton<FavoritesRepository>(
      () => FavoritesRepository(service: locator<FavoritesService>()));
  locator.registerLazySingleton<FavoritesBloc>(
      () => FavoritesBloc(repository: locator<FavoritesRepository>()));
}
