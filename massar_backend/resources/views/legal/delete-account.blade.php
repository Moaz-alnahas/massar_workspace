@extends('legal.layout')
@section('title', 'Delete your account')
@section('content')
<section lang="en">
    <h1>Delete your account</h1>
    <div class="meta">Massar — Syria tourism guide</div>

    <h2>In the app (fastest)</h2>
    <ol>
        <li>Open Massar and sign in.</li>
        <li>Go to the <strong>Profile</strong> tab.</li>
        <li>Tap <strong>Delete account</strong>, enter your password and confirm.</li>
    </ol>

    <h2>Cannot open the app?</h2>
    @if ($supportEmail)
        <p>Email <a href="mailto:{{ $supportEmail }}">{{ $supportEmail }}</a> from the address you signed up with (or tell us the phone number on the account) and ask us to delete it. We will confirm the request and delete the account.</p>
    @else
        <p>Contact details are being set up.</p>
    @endif

    <h2>What is deleted</h2>
    <p>Your profile (name, phone number or email, photo), your favourites, your ratings and any pending verification codes are deleted. This cannot be undone. Technical server logs that do not identify your account may be kept for a limited time for security.</p>

    <p><a href="{{ url('/privacy') }}">Privacy Policy</a></p>
</section>

<section lang="ar" class="rtl">
    <h1>حذف الحساب</h1>
    <div class="meta">مسار — دليل السياحة في سوريا</div>

    <h2>من داخل التطبيق (الأسرع)</h2>
    <ol>
        <li>افتح مسار وسجّل الدخول.</li>
        <li>انتقل إلى تبويب <strong>حسابي</strong>.</li>
        <li>اضغط <strong>حذف الحساب</strong> ثم أدخل كلمة المرور وأكّد.</li>
    </ol>

    <h2>لا تستطيع فتح التطبيق؟</h2>
    @if ($supportEmail)
        <p>راسلنا على <a href="mailto:{{ $supportEmail }}">{{ $supportEmail }}</a> من البريد الذي سجّلت به (أو أخبرنا برقم الهاتف المسجّل في الحساب) واطلب حذفه. سنؤكد الطلب ثم نحذف الحساب.</p>
    @else
        <p>بيانات التواصل قيد الإعداد.</p>
    @endif

    <h2>ما الذي يُحذف</h2>
    <p>يُحذف ملفك الشخصي (الاسم ورقم الهاتف أو البريد والصورة) ومفضلتك وتقييماتك وأي رموز تحقق معلّقة. لا يمكن التراجع عن ذلك. قد تُحفظ السجلات التقنية للخادم التي لا تعرّف بحسابك لفترة محدودة لأسباب أمنية.</p>

    <p><a href="{{ url('/privacy') }}">سياسة الخصوصية</a></p>
</section>
@endsection
