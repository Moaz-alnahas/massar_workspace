import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/settings/settings_state.dart';

/// Every word the app shows, in English and Arabic.
///
/// `context.s.login` picks the active language. Without the delegate (a bare
/// `MaterialApp` in a test) it falls back to English, the app's default.
///
/// Texts that come from the *server* (offer and city names, error messages)
/// are translated by [message] when we know them, and shown as received
/// otherwise.
class AppStrings {
  final String code;
  const AppStrings(this.code);

  static const delegate = _AppStringsDelegate();

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ??
      const AppStrings(AppLanguage.english);

  bool get isArabic => code == AppLanguage.arabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ---- navigation
  String get navProfile => _t('Profile', 'حسابي');
  String get navFavorite => _t('Favorite', 'المفضلة');
  String get navHome => _t('Home', 'الرئيسية');
  String get navSearch => _t('Search', 'بحث');
  String get navMap => _t('Map', 'الخريطة');

  // ---- general
  String get appName => _t('Massar', 'مسار');
  String get tryAgain => _t('Try again', 'حاول مرة أخرى');
  String get save => _t('Save', 'حفظ');
  String get cancel => _t('Cancel', 'إلغاء');

  // ---- login
  String get loginTitle => _t('Login to Massar', 'تسجيل الدخول إلى مسار');
  String get phoneOrEmail => _t('Phone number or email', 'رقم الهاتف أو البريد الإلكتروني');
  String get password => _t('Password', 'كلمة المرور');
  String get login => _t('Login', 'تسجيل الدخول');
  String get noAccountQuestion => _t("Don't have an account? ", 'ليس لديك حساب؟ ');
  String get signUp => _t('Sign up', 'إنشاء حساب');
  String get registerGoogle => _t('Continue with Google', 'المتابعة باستخدام Google');
  String get orDivider => _t('or', 'أو');
  String get registerFacebook => _t('Register Facebook', 'التسجيل عبر Facebook');

  // ---- sign up
  String get createAccount => _t('Create account', 'إنشاء حساب');
  String get phoneNumber => _t('Phone number', 'رقم الهاتف');
  String get passwordMin => _t('Password (at least 6 characters)', 'كلمة المرور (6 أحرف على الأقل)');
  String get confirmPassword => _t('Confirm password', 'تأكيد كلمة المرور');
  String get signUpHint => _t(
        'Syrian number: we send a code on WhatsApp to confirm it. No Syrian number? Use "Continue with Google" below.',
        'رقم سوري: نرسل رمز تأكيد على واتساب. ليس لديك رقم سوري؟ استخدم "المتابعة باستخدام Google" في الأسفل.',
      );
  String get haveAccountQuestion => _t('Already have an account? ', 'لديك حساب بالفعل؟ ');

  // ---- verification code
  String get verifyNumber => _t('Verify number', 'تأكيد الرقم');
  String get codeSentTo => _t('We sent a 6-digit code to your WhatsApp number', 'أرسلنا رمزاً من 6 أرقام إلى رقمك على واتساب');
  String get verifyEmail => _t('Verify email', 'تأكيد البريد الإلكتروني');
  String get codeSentToEmail => _t(
        'We sent a 6-digit code to your email. Check your spam folder if you cannot find it.',
        'أرسلنا رمزاً من 6 أرقام إلى بريدك الإلكتروني. إذا لم تجده فتحقق من مجلد الرسائل غير المرغوب فيها.',
      );
  String get sendingNewCode => _t('Sending a new code...', 'جارٍ إرسال رمز جديد...');
  String get codeExpired => _t('The code has expired', 'انتهت صلاحية الرمز');
  String codeValidFor(String time) => _t('Code valid for $time', 'الرمز صالح لمدة $time');
  String get resendCode => _t('Resend code', 'إعادة إرسال الرمز');
  String get verify => _t('Verify', 'تأكيد');
  String get enterCode => _t('Enter the code', 'أدخل الرمز');
  String resendIn(String time) => _t('Resend code in $time', 'إعادة إرسال الرمز بعد $time');

  // ---- complete profile (right after sign-up)
  String get completeProfile => _t('Complete your profile', 'أكمل ملفك الشخصي');
  String get completeProfileHint => _t(
        'Add your name and a photo so people know who you are.',
        'أضف اسمك وصورتك ليعرفك الآخرون.',
      );
  String get addPhoto => _t('Add a photo', 'إضافة صورة');
  String get changePhoto => _t('Change photo', 'تغيير الصورة');
  String get optional => _t('Optional', 'اختياري');
  String get chooseFromGallery => _t('Choose from gallery', 'اختيار من المعرض');
  String get takePhoto => _t('Take a photo', 'التقاط صورة');
  String get removePhoto => _t('Remove photo', 'إزالة الصورة');
  String get continueLabel => _t('Continue', 'متابعة');

  // ---- home
  String get offers => _t('Offers', 'العروض');
  String get city => _t('Governorate', 'المحافظة');
  String get cities => _t('Governorates', 'المحافظات');
  String get noOffers => _t('No offers available', 'لا توجد عروض');
  String get noCities => _t('No cities available', 'لا توجد محافظات');
  String price(Object value) => _t('Price: \$$value', 'السعر: \$$value');
  String discount(Object value) => _t('Discount: $value%', 'الخصم: $value%');
  String get seeAll => _t('See all', 'عرض الكل');

  // ---- favorites
  String get needFavorite => _t('No favorites yet. Tap the heart on any place to save it here.', 'لا توجد مفضلة بعد. اضغط على القلب في أي مكان لحفظه هنا.');
  String get loginToFavorite => _t('Sign in to save your favorite places.', 'سجّل الدخول لحفظ أماكنك المفضلة.');
  String get addToFavorites => _t('Add to favorites', 'أضف إلى المفضلة');
  String get removeFromFavorites => _t('Remove from favorites', 'إزالة من المفضلة');

  // ---- search
  String get searchPlaces => _t('Search places', 'ابحث عن أماكن');
  String get sortTopRated => _t('Top rated', 'الأعلى تقييماً');
  String get sortName => _t('Name (A-Z)', 'الاسم (أ-ي)');
  String get all => _t('All', 'الكل');
  String get restaurants => _t('Restaurants', 'مطاعم');
  String get allCities => _t('All cities', 'كل المحافظات');
  String get noResults => _t('No results found', 'لا توجد نتائج');
  String get signInToViewPrice => _t('Sign in to view price', 'سجّل الدخول لعرض السعر');
  String resultsCount(int n) => n == 1 ? _t('1 result', 'نتيجة واحدة') : _t('$n results', n > 10 ? '$n نتيجة' : '$n نتائج');
  String placeType(String type) => switch (type) {
        'restaurant' => _t('Restaurant', 'مطعم'),
        'landmark' => _t('Landmark', 'معلم'),
        _ => type.isEmpty ? type : type[0].toUpperCase() + type.substring(1),
      };
  String get loadMore => _t('Load more', 'تحميل المزيد');
  String get couldNotLoadMore => _t("Couldn't load more results", 'تعذّر تحميل المزيد من النتائج');

  // ---- profile
  String get editProfile => _t('Edit profile', 'تعديل الملف الشخصي');
  String get changeLanguage => _t('Language', 'اللغة');
  String get changePassword => _t('Change password', 'تغيير كلمة المرور');
  String get about => _t('About', 'عن التطبيق');
  String get darkMode => _t('Dark mode', 'الوضع الداكن');
  String get logout => _t('Log out', 'تسجيل الخروج');
  String get loginToViewProfile => _t('Sign in to see and manage your account.', 'سجّل الدخول لعرض حسابك وإدارته.');
  String get chooseLanguage => _t('Choose language', 'اختر اللغة');

  // ---- edit name
  String get nameLabel => _t('Name', 'الاسم');
  String get nameHint => _t('Your name', 'اسمك');
  String get nameUpdated => _t('Name updated', 'تم تحديث الاسم');

  // ---- city / place pages

  // ---- delete account
  String get deleteAccount => _t('Delete account', 'حذف الحساب');
  String get deleteMyAccount => _t('Delete my account', 'حذف حسابي');
  String get deleteAccountWarning => _t(
        'Your profile, photo, favourites and ratings will be deleted. This cannot be undone.',
        'سيتم حذف ملفك الشخصي وصورتك ومفضلتك وتقييماتك. لا يمكن التراجع عن ذلك.',
      );
  String get deleteAccountQuestion => _t('Delete your account for good?', 'هل تريد حذف حسابك نهائياً؟');
  String get delete => _t('Delete', 'حذف');
  String get accountDeleted => _t('Your account has been deleted', 'تم حذف حسابك');

  // ---- change password
  String get currentPassword => _t('Current password', 'كلمة المرور الحالية');
  String get newPassword => _t('New password (at least 6 characters)', 'كلمة المرور الجديدة (6 أحرف على الأقل)');
  String get confirmNewPassword => _t('Confirm new password', 'تأكيد كلمة المرور الجديدة');
  String get passwordChanged => _t('Password changed', 'تم تغيير كلمة المرور');

  // ---- helper lines (short "what does this do" text near actions)
  String get homeCitiesHelp => _t('Pick a governorate to explore its landmarks, souqs and restaurants.', 'اختر محافظة لاستكشاف معالمها، أسواقها، ومطاعمها.');
  String get homeOffersHelp => _t('Tap an offer to open the restaurant and see the full discount.', 'اضغط على العرض لفتح المطعم ومعرفة قيمة الخصم كاملة.');
  String get searchHelp => _t('Type a name, then narrow the results by type, city or order.', 'اكتب اسم المكان ثم صفِّ النتائج حسب النوع أو المحافظة أو الترتيب.');
  String get favoritesHelp => _t('Places you saved. Tap the heart to remove one.', 'الأماكن التي حفظتها. اضغط على القلب لإزالتها.');
  String get favoriteButtonHelp => _t('Save this place to find it quickly in Favorites.', 'احفظ هذا المكان لتجده بسرعة في المفضلة.');
  String callPlaceHelp(String type) => type == 'restaurant'
      ? _t('Call to book a table or ask about an offer.', 'اتصل لحجز طاولة أو للاستفسار عن عرض.')
      : _t('Call to ask about visiting.', 'اتصل للاستفسار عن الزيارة.');
  String get noPhoneHelp => _t('This place has not added a phone number yet.', 'لم يُضف هذا المكان رقم هاتف بعد.');
  String get loginHelp => _t('Use the phone number or email you signed up with.', 'استخدم رقم الهاتف أو البريد الإلكتروني الذي سجّلت به.');
  String get changePasswordHelp => _t('Enter your current password, then choose a new one of at least 6 characters.', 'أدخل كلمة المرور الحالية ثم اختر كلمة جديدة من 6 أحرف على الأقل.');
  String get editProfileHelp => _t('This name is shown on your profile.', 'يظهر هذا الاسم في ملفك الشخصي.');
  String get loginToSeeMore => _t('Sign in to save favorites and see prices.', 'سجّل الدخول لحفظ المفضلة وعرض الأسعار.');
  String get mapHelp => _t('Browse the map of Syria. Places will appear here once their locations are added.', 'تصفّح خريطة سوريا. ستظهر الأماكن هنا بعد إضافة مواقعها.');
  String get retryHelp => _t('Check your connection, then try again.', 'تحقق من اتصالك ثم حاول مرة أخرى.');

  // ---- profile menu descriptions
  String get editProfileSub => _t('Change your name and photo', 'غيّر اسمك وصورتك');
  String get languageSub => _t('Arabic or English', 'العربية أو الإنجليزية');
  String get darkModeSub => _t('Easier on the eyes at night', 'أريح للعين ليلاً');
  String get changePasswordSub => _t('Keep your account secure', 'حافظ على أمان حسابك');
  String get aboutSub => _t('Version and app information', 'الإصدار ومعلومات التطبيق');
  String get deleteAccountSub => _t('Permanently remove your account and data', 'إزالة حسابك وبياناتك نهائياً');
  String get aboutText => _t('Massar helps you discover the landmarks, souqs, restaurants and offers of every Syrian governorate.', 'يساعدك مسار على اكتشاف معالم المحافظات السورية وأسواقها ومطاعمها وأحدث العروض.');

  // ---- place details / offers
  String get call => _t('Call', 'اتصال');
  String callPlace(String type) => type == 'restaurant' ? _t('Call the restaurant', 'اتصل بالمطعم') : _t('Call', 'اتصال');
  String get couldNotCall => _t('Could not open the phone app', 'تعذّر فتح تطبيق الهاتف');
  String get priceRange => _t('Price range', 'نطاق الأسعار');
  String get openingHours => _t('Opening hours', 'أوقات العمل');
  String hoursRange(String from, String to) => _t('$from - $to', 'من $from إلى $to');
  String get notSpecified => _t('Not specified', 'غير محدد');
  String get placeOffers => _t('Offers at this place', 'عروض هذا المكان');
  String get noPlaceOffers => _t('No offers right now. Check back soon.', 'لا توجد عروض حالياً. تابعنا قريباً.');
  String percentOff(String value) => _t('$value% OFF', 'خصم $value%');
  String priceWas(String value) => _t('Was \$$value', 'كان \$$value');
  String priceNow(String value) => _t('Now \$$value', 'الآن \$$value');
  String youSave(String value) => _t('You save \$$value', 'توفّر \$$value');
  String get viewPlace => _t('View place', 'عرض المكان');
  String get cityOffer => _t('City offer', 'عرض للمحافظة');
  String get selectedOffer => _t('The offer you opened', 'العرض الذي فتحته');
  String get description => _t('About this place', 'عن هذا المكان');
  String ratingLabel(String value) => _t('Rating $value of 5', 'التقييم $value من 5');
  String get placeNotFound => _t('This place is no longer available.', 'هذا المكان لم يعد متاحاً.');
  String get directions => _t('Directions', 'الاتجاهات');
  String get directionsHelp => _t('See the driving route from where you are.', 'اعرض طريق القيادة من موقعك الحالي.');
  String get noLocationHelp => _t('Opens Google Maps to search for this place.', 'يفتح خرائط Google للبحث عن هذا المكان.');
  String get openInGoogleMaps => _t('Open in Google Maps', 'فتح في خرائط Google');
  String get couldNotOpenMaps => _t('Could not open the maps app', 'تعذّر فتح تطبيق الخرائط');

  // ---- map route
  String routeTo(String name) => _t('Route to $name', 'الطريق إلى $name');
  String get yourLocation => _t('Your location', 'موقعك');
  String get findingLocation => _t('Finding your location...', 'جارٍ تحديد موقعك...');
  String get loadingRoute => _t('Getting the driving route...', 'جارٍ تحميل طريق القيادة...');
  String get locationServiceOff => _t('Location is turned off. Turn it on to see the route from where you are.', 'خدمة الموقع متوقفة. فعّلها لعرض الطريق من موقعك.');
  String get turnOnLocation => _t('Turn on location', 'تفعيل الموقع');
  String get locationDenied => _t('Allow location access to see the route from where you are.', 'اسمح بالوصول إلى موقعك لعرض الطريق منه.');
  String get allowLocation => _t('Allow location', 'السماح بالموقع');
  String get locationDeniedForever => _t('Location access is blocked for Massar. Open the app settings and allow it.', 'الوصول إلى الموقع محظور لتطبيق مسار. افتح إعدادات التطبيق واسمح به.');
  String get openSettings => _t('Open settings', 'فتح الإعدادات');
  String get locationError => _t("Couldn't get your location. Try again.", 'تعذّر تحديد موقعك. حاول مرة أخرى.');
  String get straightLineNote => _t('Driving route unavailable, showing a straight line. Open Google Maps for turn-by-turn directions.', 'طريق القيادة غير متاح، يظهر خط مستقيم. افتح خرائط Google للاتجاهات خطوة بخطوة.');
  String get routeHelp => _t('The gold line is the driving route from you to the place.', 'الخط الذهبي هو طريق القيادة من موقعك إلى المكان.');
  String get showWholeRoute => _t('Show the whole route', 'عرض الطريق كاملاً');
  String distanceKm(String value) => _t('$value km', '$value كم');
  String distanceM(String value) => _t('$value m', '$value م');
  String durationMin(int minutes) => _t('$minutes min', '$minutes د');
  String durationHours(int hours, int minutes) => minutes == 0 ? _t('$hours h', '$hours س') : _t('$hours h $minutes min', '$hours س $minutes د');
  String straightDistance(String distance) => _t('$distance in a straight line', '$distance بخط مستقيم');

  // ---- phone / address on a place
  String get phoneLabel => _t('Phone', 'الهاتف');
  String get noPhoneYet => _t('Not added yet', 'لم يُضف بعد');
  String get addressLabel => _t('Address', 'العنوان');

  // ---- ratings
  String get ratings => _t('Ratings', 'التقييمات');
  String ratingsCount(int n) => switch (n) {
        0 => _t('No ratings yet', 'لا توجد تقييمات بعد'),
        1 => _t('1 rating', 'تقييم واحد'),
        2 => _t('2 ratings', 'تقييمان'),
        _ when n <= 10 => _t('$n ratings', '$n تقييمات'),
        _ => _t('$n ratings', '$n تقييماً'),
      };
  String get yourRating => _t('Your rating', 'تقييمك');
  String get ratePlace => _t('Rate this place', 'قيّم هذا المكان');
  String get tapToRate => _t('Tap the stars to rate. Your rating updates the average for everyone.', 'اضغط على النجوم للتقييم. يُحدّث تقييمك المتوسط للجميع.');
  String get tapToChangeRating => _t('Tap the stars to change your rating.', 'اضغط على النجوم لتغيير تقييمك.');
  String get signInToRate => _t('Sign in to rate this place', 'سجّل الدخول لتقييم هذا المكان');
  String get commentHint => _t('Add a short comment (optional)', 'أضف تعليقاً قصيراً (اختياري)');
  String get saveRating => _t('Save rating', 'حفظ التقييم');
  String get removeRating => _t('Remove my rating', 'حذف تقييمي');
  String get ratingSaved => _t('Thanks! Your rating was saved', 'شكراً! تم حفظ تقييمك');
  String get ratingRemoved => _t('Your rating was removed', 'تم حذف تقييمك');
  String starsLabel(int n) => n == 1 ? _t('1 star', 'نجمة واحدة') : _t('$n stars', '$n نجوم');

  // ---- home: top rated, who we are
  String get topRatedRestaurants => _t('Top rated restaurants', 'أعلى المطاعم تقييماً');
  String get topRatedHelp => _t('Ranked by the stars Massar users give.', 'مرتّبة حسب تقييمات مستخدمي مسار.');
  String get whoWeAre => _t('Who we are', 'من نحن');
  String get whoWeAreText => _t(
        'Massar is a guide to the history of Syria: the landmarks, souqs, nature and restaurants of every governorate, with their offers and the route to them.',
        'مسار دليلك إلى تاريخ سوريا: معالم كل محافظة وأسواقها وطبيعتها ومطاعمها، مع العروض والطريق إليها.',
      );
  String get followUs => _t('Follow us', 'تابعنا');
  String get couldNotOpenLink => _t('Could not open the link', 'تعذّر فتح الرابط');

  String get placesDataAttribution => _t('Places data: © OpenStreetMap contributors', 'بيانات الأماكن: © مساهمو OpenStreetMap');

  // ---- home: header and the "advertise here" banner
  String get notifications => _t('Notifications', 'الإشعارات');
  String get noNotifications => _t('No notifications yet.', 'لا توجد إشعارات بعد.');
  String get advertiseTitle => _t('Advertise your offers here', 'أعلن عن عروضك هنا');
  String get advertiseText => _t('Reach travellers in Syria with Massar', 'وصل لمسافري سوريا عبر مسار');

  // ---- categories
  String categoryName(String? id) => switch (id) {
        PlaceCategory.religiousHistorical => _t('Religious & Historical', 'ديني وتاريخي'),
        PlaceCategory.palacesMuseums => _t('Palaces & Museums', 'قصور ومتاحف'),
        PlaceCategory.heritageSouqs => _t('Heritage Souqs', 'أسواق تراثية'),
        PlaceCategory.natureViews => _t('Nature & Views', 'طبيعي وإطلالات'),
        PlaceCategory.restaurantsCafes => _t('Restaurants & Cafes', 'مطاعم ومقاهي'),
        _ => '',
      };

  /// A place's tag: its category, or its type when it has none.
  String placeTag(Place place) => place.category == null ? placeType(place.type) : categoryName(place.category);

  // ---- a place's heritage details
  String get details => _t('Details', 'التفاصيل');
  String get eraLabel => _t('Period', 'العصر');
  String get bestTimeLabel => _t('Best time to visit', 'أفضل وقت للزيارة');
  String get highlights => _t('Highlights', 'أبرز المعالم');

  /// Prices and hours the data file gives in Arabic words.
  String dataLabel(String text) => isArabic
      ? text
      : switch (text) {
          'مجاني' => 'Free',
          'رمزي' => 'Small fee',
          'رمزي (تذكرة القارب)' => 'Small fee (boat ticket)',
          'مفتوح 24 ساعة' => 'Open 24 hours',
          'مفتوح طوال اليوم' => 'Open all day',
          'مفتوح نهاراً' => 'Open during the day',
          _ => text,
        };

  // ---- city page
  String get cityHeroHelp => _t('Landmarks, heritage souqs, restaurants and cafes', 'معالم تاريخية، أسواق تراثية، مطاعم ومقاهي');
  String searchInCity(String city) => _t('Search $city for a landmark, souq or restaurant...', 'ابحث في $city عن معلم، سوق، أو مطعم...');
  String get placeCategories => _t('Categories', 'أصناف الأماكن');
  String placesIn(String city, int n) => _t('Places in $city ($n)', 'الأماكن السياحية في $city (${_arabicPlaces(n)})');
  static String _arabicPlaces(int n) => switch (n) {
        1 => 'مكان واحد',
        2 => 'مكانان',
        >= 3 && <= 10 => '$n أماكن',
        _ => '$n مكاناً',
      };
  String get showOnMap => _t('Show on the map', 'عرض على الخريطة');
  String get noPlacesForFilter => _t('No places match this filter.', 'لا توجد أماكن تطابق هذا الاختيار.');

  // ---- profile photo
  String get profilePhoto => _t('Profile photo', 'صورة الملف الشخصي');
  String get deletePhoto => _t('Delete photo', 'حذف الصورة');
  String get photoUpdated => _t('Profile photo updated', 'تم تحديث صورة الملف الشخصي');
  String get photoDeleted => _t('Profile photo deleted', 'تم حذف صورة الملف الشخصي');
  String get changePhotoHelp => _t('Tap your photo to change or delete it.', 'اضغط على صورتك لتغييرها أو حذفها.');
  String get changePhotoSemantics => _t('Profile photo. Double tap to change it.', 'صورة الملف الشخصي. اضغط مرتين لتغييرها.');

  /// Messages the app and the server produce (always in English at the
  /// source). Unknown ones - and everything in English - are returned as is.
  String message(String? raw) {
    if (raw == null) return '';
    if (!isArabic) return raw;
    return _arabicMessages[raw.trim()] ?? raw;
  }

  static const _arabicMessages = <String, String>{
    // produced by the app
    'Please enter your phone number or email, and password': 'الرجاء إدخال رقم الهاتف أو البريد الإلكتروني وكلمة المرور',
    'Password must be at least 6 characters': 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل',
    'Enter the 6-digit code': 'أدخل الرمز المكوّن من 6 أرقام',
    'Enter the 6-digit code.': 'أدخل الرمز المكوّن من 6 أرقام.',
    'Please enter your name': 'الرجاء إدخال اسمك',
    'The name is too long': 'الاسم طويل جداً',
    'Please fill in all the fields': 'الرجاء تعبئة جميع الحقول',
    'The new passwords do not match': 'كلمتا المرور الجديدتان غير متطابقتين',
    'The passwords do not match': 'كلمتا المرور غير متطابقتين',
    // network problems (see NetworkMessages)
    'Could not connect to the server. Check your internet connection and try again.':
        'تعذّر الاتصال بالخادم. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.',
    'The server took too long to respond. Please try again.': 'استغرق الخادم وقتاً طويلاً للرد. حاول مرة أخرى.',
    'Something went wrong on our side. Please try again later.': 'حدث خطأ من جهتنا. حاول مرة أخرى لاحقاً.',
    'Something went wrong. Please try again.': 'حدث خطأ ما. حاول مرة أخرى.',
    'Could not open the photo': 'تعذّر فتح الصورة',
    'Please enter your password': 'الرجاء إدخال كلمة المرور',
    'This action is not allowed.': 'هذا الإجراء غير مسموح.',
    'Admin accounts cannot be deleted here.': 'لا يمكن حذف حسابات المشرفين من هنا.',
    // produced by the server
    'Invalid credentials': 'بيانات الدخول غير صحيحة',
    'No account found with this number': 'لا يوجد حساب بهذا الرقم',
    'Please confirm your phone number first.': 'الرجاء تأكيد رقم هاتفك أولاً.',
    'This number is already registered. Please log in.': 'هذا الرقم مسجّل بالفعل. الرجاء تسجيل الدخول.',
    'This number is already verified. Please log in.': 'تم تأكيد هذا الرقم بالفعل. الرجاء تسجيل الدخول.',
    'To sign up with an email, use "Continue with Google".': 'للتسجيل بالبريد الإلكتروني استخدم "المتابعة باستخدام Google".',
    'Google sign-in is not set up yet.': 'تسجيل الدخول باستخدام Google غير مفعّل بعد.',
    'Google sign-in failed. Please try again.': 'فشل تسجيل الدخول باستخدام Google. حاول مرة أخرى.',
    'No account found with this email': 'لا يوجد حساب بهذا البريد الإلكتروني',
    'Please confirm your email first.': 'الرجاء تأكيد بريدك الإلكتروني أولاً.',
    'This email is already verified. Please log in.': 'تم تأكيد هذا البريد الإلكتروني بالفعل. الرجاء تسجيل الدخول.',
    'Too many codes requested for this email. Try again later.': 'طلبتَ رموزاً كثيرة لهذا البريد الإلكتروني. حاول لاحقاً.',
    'The code is incorrect.': 'الرمز غير صحيح.',
    'The code has expired. Request a new one.': 'انتهت صلاحية الرمز. اطلب رمزاً جديداً.',
    'Too many wrong attempts. Request a new code.': 'محاولات خاطئة كثيرة. اطلب رمزاً جديداً.',
    'Too many codes requested for this number. Try again later.': 'طلبتَ رموزاً كثيرة لهذا الرقم. حاول لاحقاً.',
    'We could not send the code right now. Please try again in a moment.': 'تعذّر إرسال الرمز الآن. حاول مرة أخرى بعد قليل.',
    'Enter a valid phone number.': 'أدخل رقم هاتف صحيحاً.',
    'Current password is incorrect': 'كلمة المرور الحالية غير صحيحة',
    'The name has already been taken.': 'هذا الاسم مستخدم بالفعل.',
    'The email has already been taken.': 'هذا البريد الإلكتروني مستخدم بالفعل.',
    'The new password field must be at least 6 characters.': 'يجب أن تتكون كلمة المرور الجديدة من 6 أحرف على الأقل.',
    'The new password field confirmation does not match.': 'تأكيد كلمة المرور الجديدة غير متطابق.',
    'The image field must be an image.': 'يجب أن يكون الملف صورة.',
    'The image field must be a file.': 'يجب أن يكون الملف صورة.',
    'The image field must be a file of type: jpeg, png, jpg, gif, webp.':
        'يجب أن تكون الصورة بصيغة jpeg أو png أو jpg أو gif أو webp.',
    'The image field must not be greater than 2048 kilobytes.': 'يجب ألا يتجاوز حجم الصورة 2 ميغابايت.',
    'Validation failed': 'البيانات المدخلة غير صالحة',
    'Please sign in to rate places.': 'سجّل الدخول لتقييم الأماكن.',
    'Place not found': 'هذا المكان لم يعد متاحاً.',
    'Could not save the photo. Please try again.': 'تعذّر حفظ الصورة. حاول مرة أخرى.',
    'The avatar field must be an image.': 'يجب أن يكون الملف صورة.',
    'The avatar field must be a file.': 'يجب أن يكون الملف صورة.',
    'The avatar field must be a file of type: jpeg, png, jpg, gif, webp.':
        'يجب أن تكون الصورة بصيغة jpeg أو png أو jpg أو gif أو webp.',
    'The avatar field must not be greater than 4096 kilobytes.': 'يجب ألا يتجاوز حجم الصورة 4 ميغابايت.',
    'Too Many Attempts.': 'محاولات كثيرة. حاول لاحقاً.',
    'Unauthenticated.': 'يجب تسجيل الدخول أولاً.',
  };
}

extension AppStringsContext on BuildContext {
  AppStrings get s => AppStrings.of(this);
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppLanguage.supported.contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings(isSupported(locale) ? locale.languageCode : AppLanguage.english));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
