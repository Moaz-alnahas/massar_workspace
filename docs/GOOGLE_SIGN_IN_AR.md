# تفعيل "المتابعة باستخدام Google"

التسجيل بالإيميل صار عن طريق Google فقط (Google بيكون مأكد الإيميل، فما في كود).
الزر بيضل مخفي بالتطبيق لحد ما تحط الـ Web client ID.

## 1. Google Cloud Console
1. افتح https://console.cloud.google.com واختار نفس المشروع اللي فيه مفتاح الخرائط.
2. **Google Auth Platform** (كان اسمها OAuth consent screen): اختار External، اكتب اسم التطبيق "مسار" وإيميلك، واحفظ. بعدين من **Audience** اضغط **Publish app** لحتى يقدر أي حد يسجل.
3. **Google Auth Platform > Clients > Create client** (أو APIs & Services > Credentials):
   - **Android**: Package name = `com.example.massar`، و SHA-1 من الأمر:
     `cd massar/android && ./gradlew signingReport` (خود SHA1 تبع `debug`، وإذا عندك مفتاح release ضيف client تاني بالـ SHA-1 تبعه، وإذا بتنشر على Google Play ضيف كمان SHA-1 تبع "App signing key" من Play Console).
   - **Web application**: بدون أي إعدادات إضافية. انسخ الـ **Client ID** تبعه (بينتهي بـ `.apps.googleusercontent.com`).

## 2. السيرفر (Render)
ضيف متغير `GOOGLE_CLIENT_ID` = الـ Web client ID.

## 3. التطبيق
بملف `massar/lib/app/core/config/app_config.dart` حط الـ Web client ID مكان `defaultValue: ''`
(أو ابني مع `--dart-define=GOOGLE_WEB_CLIENT_ID=...`). بعدها:
```
cd massar
flutter pub get
flutter build apk
```

## ملاحظات
- لازم الـ Web client ID نفسه بالتطبيق والسيرفر. الـ Android client ما بينحط بالكود، بس لازم يكون موجود بنفس المشروع.
- إذا ظهر "فشل تسجيل الدخول باستخدام Google" أول مرة، غالباً الـ SHA-1 غلط أو مو مضاف.
- حسابات الإيميل القديمة بتضل تسجل دخول بالإيميل وكلمة المرور، وإذا سجل صاحبها بـ Google بنفس الإيميل بيفوت على نفس الحساب.
