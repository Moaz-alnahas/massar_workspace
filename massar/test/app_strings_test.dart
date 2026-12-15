import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/l10n/app_strings.dart';

void main() {
  const en = AppStrings('en');
  const ar = AppStrings('ar');

  test('English returns the text and messages as they are', () {
    expect(en.login, 'Login');
    expect(en.message('Invalid credentials'), 'Invalid credentials');
    expect(en.message(null), '');
    expect(en.price(50), 'Price: \$50');
    expect(en.discount(21), 'Discount: 21%');
    expect(en.resultsCount(1), '1 result');
    expect(en.resultsCount(3), '3 results');
  });

  test('Arabic differs from English for every word the screens use', () {
    final pairs = <String, (String, String)>{
      'navProfile': (en.navProfile, ar.navProfile),
      'navFavorite': (en.navFavorite, ar.navFavorite),
      'navHome': (en.navHome, ar.navHome),
      'navSearch': (en.navSearch, ar.navSearch),
      'navMap': (en.navMap, ar.navMap),
      'directions': (en.directions, ar.directions),
      'directionsHelp': (en.directionsHelp, ar.directionsHelp),
      'noLocationHelp': (en.noLocationHelp, ar.noLocationHelp),
      'phoneLabel': (en.phoneLabel, ar.phoneLabel),
      'noPhoneYet': (en.noPhoneYet, ar.noPhoneYet),
      'addressLabel': (en.addressLabel, ar.addressLabel),
      'ratings': (en.ratings, ar.ratings),
      'yourRating': (en.yourRating, ar.yourRating),
      'ratePlace': (en.ratePlace, ar.ratePlace),
      'tapToRate': (en.tapToRate, ar.tapToRate),
      'tapToChangeRating': (en.tapToChangeRating, ar.tapToChangeRating),
      'signInToRate': (en.signInToRate, ar.signInToRate),
      'commentHint': (en.commentHint, ar.commentHint),
      'saveRating': (en.saveRating, ar.saveRating),
      'removeRating': (en.removeRating, ar.removeRating),
      'ratingSaved': (en.ratingSaved, ar.ratingSaved),
      'ratingRemoved': (en.ratingRemoved, ar.ratingRemoved),
      'topRatedRestaurants': (en.topRatedRestaurants, ar.topRatedRestaurants),
      'topRatedHotels': (en.topRatedHotels, ar.topRatedHotels),
      'topRatedHelp': (en.topRatedHelp, ar.topRatedHelp),
      'whoWeAre': (en.whoWeAre, ar.whoWeAre),
      'whoWeAreText': (en.whoWeAreText, ar.whoWeAreText),
      'followUs': (en.followUs, ar.followUs),
      'couldNotOpenLink': (en.couldNotOpenLink, ar.couldNotOpenLink),
      'placesDataAttribution': (en.placesDataAttribution, ar.placesDataAttribution),
      'searchInCity': (en.searchInCity, ar.searchInCity),
      'noPlacesForFilter': (en.noPlacesForFilter, ar.noPlacesForFilter),
      'showAllPlaces': (en.showAllPlaces(42), ar.showAllPlaces(42)),
      'placesIn': (en.placesIn('X'), ar.placesIn('X')),
      'allPlacesHelp': (en.allPlacesHelp('X'), ar.allPlacesHelp('X')),
      'callNumber': (en.callNumber('1'), ar.callNumber('1')),
      'openInGoogleMaps': (en.openInGoogleMaps, ar.openInGoogleMaps),
      'couldNotOpenMaps': (en.couldNotOpenMaps, ar.couldNotOpenMaps),
      'yourLocation': (en.yourLocation, ar.yourLocation),
      'findingLocation': (en.findingLocation, ar.findingLocation),
      'loadingRoute': (en.loadingRoute, ar.loadingRoute),
      'locationServiceOff': (en.locationServiceOff, ar.locationServiceOff),
      'turnOnLocation': (en.turnOnLocation, ar.turnOnLocation),
      'locationDenied': (en.locationDenied, ar.locationDenied),
      'allowLocation': (en.allowLocation, ar.allowLocation),
      'locationDeniedForever': (en.locationDeniedForever, ar.locationDeniedForever),
      'openSettings': (en.openSettings, ar.openSettings),
      'locationError': (en.locationError, ar.locationError),
      'straightLineNote': (en.straightLineNote, ar.straightLineNote),
      'routeHelp': (en.routeHelp, ar.routeHelp),
      'showWholeRoute': (en.showWholeRoute, ar.showWholeRoute),
      'profilePhoto': (en.profilePhoto, ar.profilePhoto),
      'deletePhoto': (en.deletePhoto, ar.deletePhoto),
      'photoUpdated': (en.photoUpdated, ar.photoUpdated),
      'photoDeleted': (en.photoDeleted, ar.photoDeleted),
      'changePhotoHelp': (en.changePhotoHelp, ar.changePhotoHelp),
      'changePhotoSemantics': (en.changePhotoSemantics, ar.changePhotoSemantics),
      'routeTo': (en.routeTo('X'), ar.routeTo('X')),
      'durationHours': (en.durationHours(1, 5), ar.durationHours(1, 5)),
      'appName': (en.appName, ar.appName),
      'tryAgain': (en.tryAgain, ar.tryAgain),
      'save': (en.save, ar.save),
      'loginTitle': (en.loginTitle, ar.loginTitle),
      'phoneOrEmail': (en.phoneOrEmail, ar.phoneOrEmail),
      'password': (en.password, ar.password),
      'login': (en.login, ar.login),
      'noAccountQuestion': (en.noAccountQuestion, ar.noAccountQuestion),
      'signUp': (en.signUp, ar.signUp),
      'registerGoogle': (en.registerGoogle, ar.registerGoogle),
      'registerFacebook': (en.registerFacebook, ar.registerFacebook),
      'createAccount': (en.createAccount, ar.createAccount),
      'passwordMin': (en.passwordMin, ar.passwordMin),
      'signUpHint': (en.signUpHint, ar.signUpHint),
      'haveAccountQuestion': (en.haveAccountQuestion, ar.haveAccountQuestion),
      'verifyNumber': (en.verifyNumber, ar.verifyNumber),
      'codeSentTo': (en.codeSentTo, ar.codeSentTo),
      'sendingNewCode': (en.sendingNewCode, ar.sendingNewCode),
      'codeExpired': (en.codeExpired, ar.codeExpired),
      'codeValidFor': (en.codeValidFor('1:00'), ar.codeValidFor('1:00')),
      'resendCode': (en.resendCode, ar.resendCode),
      'verify': (en.verify, ar.verify),
      'offers': (en.offers, ar.offers),
      'cities': (en.cities, ar.cities),
      'noOffers': (en.noOffers, ar.noOffers),
      'noCities': (en.noCities, ar.noCities),
      'price': (en.price(1), ar.price(1)),
      'discount': (en.discount(1), ar.discount(1)),
      'needFavorite': (en.needFavorite, ar.needFavorite),
      'loginToFavorite': (en.loginToFavorite, ar.loginToFavorite),
      'searchPlaces': (en.searchPlaces, ar.searchPlaces),
      'sortTopRated': (en.sortTopRated, ar.sortTopRated),
      'sortPriceLow': (en.sortPriceLow, ar.sortPriceLow),
      'sortPriceHigh': (en.sortPriceHigh, ar.sortPriceHigh),
      'sortName': (en.sortName, ar.sortName),
      'sortNewest': (en.sortNewest, ar.sortNewest),
      'all': (en.all, ar.all),
      'restaurants': (en.restaurants, ar.restaurants),
      'hotels': (en.hotels, ar.hotels),
      'allCities': (en.allCities, ar.allCities),
      'noResults': (en.noResults, ar.noResults),
      'signInToViewPrice': (en.signInToViewPrice, ar.signInToViewPrice),
      'couldNotLoadMore': (en.couldNotLoadMore, ar.couldNotLoadMore),
      'resultsCount': (en.resultsCount(5), ar.resultsCount(5)),
      'placeType': (en.placeType('hotel'), ar.placeType('hotel')),
      'editProfile': (en.editProfile, ar.editProfile),
      'changeLanguage': (en.changeLanguage, ar.changeLanguage),
      'changePassword': (en.changePassword, ar.changePassword),
      'about': (en.about, ar.about),
      'darkMode': (en.darkMode, ar.darkMode),
      'logout': (en.logout, ar.logout),
      'loginToViewProfile': (en.loginToViewProfile, ar.loginToViewProfile),
      'chooseLanguage': (en.chooseLanguage, ar.chooseLanguage),
      'nameHint': (en.nameHint, ar.nameHint),
      'nameUpdated': (en.nameUpdated, ar.nameUpdated),
      'currentPassword': (en.currentPassword, ar.currentPassword),
      'newPassword': (en.newPassword, ar.newPassword),
      'confirmNewPassword': (en.confirmNewPassword, ar.confirmNewPassword),
      'passwordChanged': (en.passwordChanged, ar.passwordChanged),
    };

    for (final entry in pairs.entries) {
      expect(entry.value.$2, isNotEmpty, reason: '${entry.key} has no Arabic');
      expect(entry.value.$2, isNot(entry.value.$1),
          reason: '${entry.key} is not translated');
    }
  });

  test('Arabic messages: the app\'s own and the server\'s are translated', () {
    for (final english in [
      'Please enter your phone number or email, and password',
      'Password must be at least 6 characters',
      'Enter the 6-digit code',
      'Please enter your name',
      'Please fill in all the fields',
      'The new passwords do not match',
      'Invalid credentials',
      'No account found with this number',
      'Please confirm your phone number first.',
      'This number is already registered. Please log in.',
      'The code is incorrect.',
      'The code has expired. Request a new one.',
      'Too many wrong attempts. Request a new code.',
      'Too many codes requested for this number. Try again later.',
      'We could not send the code right now. Please try again in a moment.',
      'Current password is incorrect',
      'The name has already been taken.',
      'The new password field must be at least 6 characters.',
      'The new password field confirmation does not match.',
    ]) {
      final arabic = ar.message(english);
      expect(arabic, isNot(english), reason: 'not translated: $english');
      expect(RegExp(r'[؀-ۿ]').hasMatch(arabic), isTrue);
    }
  });

  test('an unknown message is shown as received (never lost)', () {
    expect(ar.message('Something new from the server'),
        'Something new from the server');
    expect(ar.message('  Invalid credentials  '), ar.message('Invalid credentials'));
  });

  test('every message the backend auth controllers can send is covered', () {
    // Reads the real controllers so a message added there without a
    // translation here is noticed.
    final sources = [
      '../massar_backend/app/Http/Controllers/Api/PhoneAuthController.php',
    ].map(File.new).where((f) => f.existsSync());
    if (sources.isEmpty) return; // the Flutter project built on its own

    // Whole string literals only: "'Enter the ' . $length . '-digit code.'"
    // is built from config and can't be matched here.
    final literal = RegExp(r"errorResponse\(\s*'([^'$]+)'\s*[,)]");
    for (final file in sources) {
      for (final match in literal.allMatches(file.readAsStringSync())) {
        final message = match.group(1)!;
        // "Enter the 6-digit code." is built from config; skipped by the regex.
        expect(ar.message(message), isNot(message),
            reason: 'no Arabic for backend message: $message');
      }
    }
  });

  test('the delegate supports English and Arabic, falling back otherwise', () async {
    const delegate = AppStrings.delegate;

    expect(delegate.isSupported(const Locale('en')), isTrue);
    expect(delegate.isSupported(const Locale('ar')), isTrue);
    expect(delegate.isSupported(const Locale('fr')), isFalse);
    expect((await delegate.load(const Locale('ar'))).isArabic, isTrue);
    expect((await delegate.load(const Locale('fr'))).isArabic, isFalse);
  });

  test('ratings count and stars read naturally in both languages', () {
    expect(en.ratingsCount(0), 'No ratings yet');
    expect(en.ratingsCount(1), '1 rating');
    expect(en.ratingsCount(5), '5 ratings');
    expect(ar.ratingsCount(1), 'تقييم واحد');
    expect(ar.ratingsCount(2), 'تقييمان');
    expect(ar.ratingsCount(5), '5 تقييمات');
    expect(ar.ratingsCount(20), '20 تقييماً');
    expect(en.starsLabel(1), '1 star');
    expect(en.starsLabel(4), '4 stars');
    expect(ar.message('Please sign in to rate places.'), isNot('Please sign in to rate places.'));
  });
}
