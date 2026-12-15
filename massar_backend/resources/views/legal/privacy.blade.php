@extends('legal.layout')
@section('title', 'Privacy Policy')
@section('content')
<section lang="en">
    <h1>Privacy Policy</h1>
    <div class="meta">Massar — Syria tourism guide</div>

    <p>This policy explains what the Massar app collects, why, and the choices you have.</p>

    <h2>What we collect</h2>
    <ul>
        <li><strong>Account details:</strong> your phone number or email address, a password (we store only a one-way hash and can never read it), your name, and an optional profile photo.</li>
        <li><strong>What you do in the app:</strong> the places you add to your favourites and the ratings you give.</li>
        <li><strong>Phone verification:</strong> to confirm your number we send a 6-digit code to it on WhatsApp, so your phone number is passed to WhatsApp (Meta) for that purpose.</li>
        <li><strong>Technical logs:</strong> our servers keep standard logs (such as IP address, app version and errors) for security and to fix problems.</li>
    </ul>
    <p>We do not ask for your location, contacts, camera roll (other than a photo you choose), or microphone, and the app contains no advertising.</p>

    <h2>How we use it</h2>
    <p>To create and secure your account, show your favourites and ratings, send verification codes, prevent abuse, and keep the service running. We do not sell your data.</p>

    <h2>Who else is involved</h2>
    <ul>
        <li>Our hosting and database providers store the data for us.</li>
        <li>WhatsApp (Meta) delivers verification codes.</li>
        <li>Google Maps displays the map page; Google handles the data that map needs under its own privacy policy.</li>
    </ul>

    <h2>Keeping and deleting your data</h2>
    <p>We keep your data while your account exists. You can delete your account at any time from the app (<strong>Profile → Delete account</strong>) or by following the steps on our <a href="{{ url('/delete-account') }}">delete account page</a>. Deleting the account removes your profile, photo, favourites, ratings and pending verification codes.</p>

    <h2>Your choices</h2>
    <p>You can change your name, photo and password inside the app, or delete your account as described above.</p>

    <h2>Children</h2>
    <p>Massar is not meant for children under 13, and we do not knowingly collect their data.</p>

    <h2>Security</h2>
    <p>Data travels over HTTPS and passwords are stored hashed. No system is perfectly secure, but we work to protect your information.</p>

    <h2>Changes</h2>
    <p>If this policy changes we will update this page.</p>

    <h2>Contact</h2>
    @if ($supportEmail)
        <p>Questions or requests: <a href="mailto:{{ $supportEmail }}">{{ $supportEmail }}</a></p>
    @else
        <p>Contact details are being set up.</p>
    @endif
</section>

<section lang="ar" class="rtl">
    <h1>سياسة الخصوصية</h1>
    <div class="meta">مسار — دليل السياحة في سوريا</div>

    <p>توضّح هذه السياسة ما الذي يجمعه تطبيق مسار، ولماذا، وما الخيارات المتاحة لك.</p>

    <h2>ما الذي نجمعه</h2>
    <ul>
        <li><strong>بيانات الحساب:</strong> رقم هاتفك أو بريدك الإلكتروني، وكلمة مرور (نحفظ فقط بصمة مشفّرة منها ولا يمكننا قراءتها)، واسمك، وصورة شخصية اختيارية.</li>
        <li><strong>نشاطك في التطبيق:</strong> الأماكن التي تضيفها إلى المفضلة والتقييمات التي تعطيها.</li>
        <li><strong>التحقق من الهاتف:</strong> لتأكيد رقمك نرسل إليه رمزاً من 6 أرقام عبر واتساب، لذلك يُمرَّر رقمك إلى واتساب (ميتا) لهذا الغرض فقط.</li>
        <li><strong>سجلات تقنية:</strong> تحتفظ خوادمنا بسجلات اعتيادية (مثل عنوان IP وإصدار التطبيق والأخطاء) لأغراض الأمان وإصلاح المشكلات.</li>
    </ul>
    <p>لا نطلب موقعك ولا جهات اتصالك ولا الوصول إلى معرض الصور (باستثناء صورة تختارها أنت) ولا الميكروفون، ولا يحتوي التطبيق على إعلانات.</p>

    <h2>كيف نستخدمها</h2>
    <p>لإنشاء حسابك وحمايته، وعرض مفضلتك وتقييماتك، وإرسال رموز التحقق، ومنع إساءة الاستخدام، وتشغيل الخدمة. نحن لا نبيع بياناتك.</p>

    <h2>الأطراف الأخرى</h2>
    <ul>
        <li>مزوّدو الاستضافة وقواعد البيانات لدينا يخزّنون البيانات نيابةً عنا.</li>
        <li>واتساب (ميتا) يوصل رموز التحقق.</li>
        <li>خرائط Google تعرض صفحة الخريطة، وتتعامل Google مع بيانات الخريطة وفق سياسة الخصوصية الخاصة بها.</li>
    </ul>

    <h2>الاحتفاظ بالبيانات وحذفها</h2>
    <p>نحتفظ ببياناتك ما دام حسابك موجوداً. يمكنك حذف حسابك في أي وقت من التطبيق (<strong>حسابي ← حذف الحساب</strong>) أو باتباع الخطوات في <a href="{{ url('/delete-account') }}">صفحة حذف الحساب</a>. يؤدي حذف الحساب إلى إزالة ملفك الشخصي وصورتك ومفضلتك وتقييماتك ورموز التحقق المعلّقة.</p>

    <h2>خياراتك</h2>
    <p>يمكنك تغيير اسمك وصورتك وكلمة مرورك من داخل التطبيق، أو حذف حسابك كما هو موضّح أعلاه.</p>

    <h2>الأطفال</h2>
    <p>مسار غير موجّه للأطفال دون 13 عاماً، ولا نجمع بياناتهم عن علم.</p>

    <h2>الأمان</h2>
    <p>تنتقل البيانات عبر HTTPS وتُحفظ كلمات المرور بشكل مشفّر. لا يوجد نظام آمن تماماً، لكننا نعمل على حماية معلوماتك.</p>

    <h2>التغييرات</h2>
    <p>إذا تغيّرت هذه السياسة فسنحدّث هذه الصفحة.</p>

    <h2>التواصل</h2>
    @if ($supportEmail)
        <p>للأسئلة والطلبات: <a href="mailto:{{ $supportEmail }}">{{ $supportEmail }}</a></p>
    @else
        <p>بيانات التواصل قيد الإعداد.</p>
    @endif
</section>
@endsection
