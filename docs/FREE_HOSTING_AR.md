# رفع مسار على استضافة مجانية (Render + Neon)

**الفكرة:** سيرفر Laravel يشتغل على **Render** (مجاني، بـ Docker)، وقاعدة البيانات PostgreSQL على **Neon** (مجانية).
التطبيق (Flutter) يبقى على الموبايل، ونبنيه برابط السيرفر الجديد.

الملفات الجاهزة في المشروع:

| الملف | شو بيعمل |
|---|---|
| `render.yaml` | إعداد Render كامل (Blueprint) |
| `massar_backend/Dockerfile` | بيبني سيرفر PHP 8.4 مع Laravel |
| `massar_backend/docker/start.sh` | عند كل تشغيل: migrations، تعبئة المحافظات والأماكن (1670 مكان من OpenStreetMap)، إنشاء حساب الأدمن، تشغيل السيرفر |
| `massar_backend/.dockerignore` | يمنع رفع `.env` و `vendor` للصورة |

> جرّبت تسلسل التشغيل كاملاً على PostgreSQL 17 (نفس نوع Neon): كل الـ migrations نجحت، 14 محافظة و1670 مكان انضافوا، `/up` و`/api/provinces` و`/login` كلهم ردّوا 200، والتشغيل التاني ما كرّر شي.

---

## 1) ارفع آخر نسخة من الكود على GitHub

آخر commit عندك من شهر 7، وكل الشغل بعده لسا مو مرفوع. من مجلد `massar_workspace`:

```bash
git status            # تأكد ما في ملف .env أو auth_state بالقائمة
git add -A
git commit -m "Prepare free hosting (Render + Neon)"
git push origin main
```

## 2) قاعدة البيانات على Neon

1. سجّل على <https://neon.com> (مجاني).
2. **New Project** → المنطقة: **AWS Europe Central (Frankfurt)** → PostgreSQL 17.
3. من **Connect** انسخ الـ connection string. **أطفِ خيار "Connection pooling"** (نريد الرابط المباشر بدون `-pooler`). شكله:
   `postgresql://USER:PASSWORD@ep-xxxx.eu-central-1.aws.neon.tech/neondb?sslmode=require`
4. احتفظ فيه لخطوة 4، ولا تحطه بأي ملف بالمشروع.

## 3) ولّد مفتاح APP_KEY جديد

```bash
cd massar_backend
php artisan key:generate --show
```
انسخ الناتج كامل (بيبدأ بـ `base64:`). لا تستعمل المفتاح الموجود بـ `.env` المحلي.

## 4) السيرفر على Render

1. سجّل على <https://render.com> بحساب GitHub.
2. **New → Blueprint** → اختر مستودع `massar_workspace` → Render بيقرأ `render.yaml` لحاله.
3. بيطلب منك هالقيم:

| المتغير | القيمة |
|---|---|
| `APP_KEY` | من خطوة 3 |
| `APP_URL` | حالياً حط `https://massar-api.onrender.com` (وعدّله بعدين إذا Render عطاك اسم مختلف) |
| `DB_URL` | رابط Neon من خطوة 2 |
| `ADMIN_EMAIL` | إيميل الأدمن تبعك |
| `ADMIN_PASSWORD` | كلمة سر قوية، **12 حرف على الأقل** (السيرفر بيرفض أقل من هيك) |
| `OTP_DRIVER` | شوف قسم "رموز واتساب" تحت |

4. **Apply** واستنى أول بناء (5 إلى 10 دقائق أول مرة).
5. بعد ما يشتغل: انسخ الرابط الحقيقي من أعلى الصفحة، وإذا مختلف عدّل `APP_URL` (Environment → Save → بيعمل redeploy).
6. بعد أول تشغيل ناجح: غيّر `SEED_ON_BOOT` إلى `false` (البيانات صارت موجودة، وهيك التشغيل بيصير أسرع).

## 5) تأكد إنه شغّال

افتح بالمتصفح:
- `https://<رابطك>/up` → صفحة خضرا
- `https://<رابطك>/api/provinces` → قائمة المحافظات JSON
- `https://<رابطك>/login` → لوحة الأدمن، ادخل بـ ADMIN_EMAIL و ADMIN_PASSWORD
- `https://<رابطك>/privacy` و `/delete-account` → صفحات Google Play

## 6) ابنِ التطبيق على السيرفر الجديد

```bash
cd massar
flutter build apk --release --dart-define=API_BASE_URL=https://<رابطك>
# أو لـ Google Play:
flutter build appbundle --release --dart-define=API_BASE_URL=https://<رابطك>
```
ما في داعي تعدّل أي كود: `local_host.dart` بياخد الرابط من `API_BASE_URL`.

---

## حدود المجاني (لازم تعرفها)

- **Render بينام بعد 15 دقيقة بدون زيارات.** أول طلب بعدها بياخد تقريباً دقيقة. عادي للتجربة والإطلاق الصغير.
- **الصور اللي بترفعها من لوحة الأدمن بتنمسح** كل ما السيرفر نام أو انعاد تشغيله (Render المجاني ما فيه قرص دائم). الحل: تخزين صور خارجي متوافق مع S3. الكود جاهز، بس تغيير متغيرات `FILESYSTEM_PUBLIC_*`. لا ترفع صور حقيقية قبل هالخطوة.
- **Render ما بيعطي Shell بالمجاني**، لهيك كل شي (migrations، الأدمن، البيانات) بيصير تلقائياً بـ `start.sh`.
- **ملاحظة:** `start.sh` بيرجّع كلمة سر الأدمن لقيمة `ADMIN_PASSWORD` عند كل تشغيل. إذا بدك تغيّرها، غيّرها من Render مو من لوحة الأدمن.
- **Neon:** 1 GB تخزين، وبينام بعد 5 دقائق (بيصحى لحاله بثواني).
- **البيانات المحلية ما بتنتقل لحالها:** المحافظات والأماكن بتنضاف من OpenStreetMap، بس العروض والصور اللي دخّلتها على جهازك لازم تنضاف من جديد من لوحة الأدمن (أو ننقلها بخطوة منفصلة).

- **دخول Google/Facebook:** إذا مفعّل، ضيف `https://<رابطك>/api/auth/google/callback` (و facebook) بإعدادات Google Cloud و Meta، وحط مفاتيحهم بمتغيرات Render.

## رموز واتساب (OTP) على السيرفر

- `log` **ما بيشتغل بالإنتاج** (السيرفر بيرفضه)، يعني التسجيل برقم الهاتف بيفشل.
- جسر واتساب (`massar_whatsapp_bridge`) **ما بينفع على Render المجاني**: بيحتاج يضل شغّال طول الوقت ويحفظ جلسة `auth_state`.
- الخيارات:
  1. **`whatsapp_bridge` من جهازك:** تشغّل الجسر على كمبيوترك مع Cloudflare Tunnel مجاني، وتحط `WHATSAPP_BRIDGE_URL` (رابط النفق) و`WHATSAPP_BRIDGE_KEY` على Render. بيشتغل بس وقت الكمبيوتر شغّال.
  2. **`whatsapp`** (WhatsApp Business Cloud API الرسمي): بيحتاج حساب Meta Business وقالب رسالة معتمد.
  3. **تأجيل:** حط `whatsapp` بدون باقي الإعدادات. التسجيل برقم الهاتف بيعطي رسالة خطأ، وكل شي غيره بيشتغل.
