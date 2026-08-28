# BabyLife App 2.2.0 — نسخه Native Flutter بازبینی‌شده

اپلیکیشن اختصاصی فروشگاه بی‌بی لایف برای `babylifeshiraz.com`.

## این پروژه PWA نیست
این سورس برای Flutter Android/iOS است و پس از Build خروجی واقعی APK/AAB و روی macOS خروجی iOS می‌دهد. فقط مرحله نهایی پرداخت برای حفظ سازگاری کامل با درگاه‌ها، ارسال و فیلدهای WooCommerce در Checkout امن سایت باز می‌شود.

## امکانات اصلی
- رابط Native و RTL
- لوگو، App Icon و Splash اختصاصی BabyLife
- صفحه اصلی، دسته‌بندی، جستجو، مرتب‌سازی و صفحه‌بندی
- جدیدترین و پرفروش‌ترین محصولات
- صفحه محصول با گالری، قیمت، موجودی، امتیاز و توضیحات
- محصولات متغیر و انتخاب رنگ/مدل
- علاقه‌مندی مهمان و همگام‌سازی بعد از ورود
- سبد خرید Native و ذخیره محلی
- خرید مهمان در صورت فعال بودن WooCommerce
- ورود/عضویت با شماره موبایل و OTP چهار رقمی IPPanel
- حساب کاربری، سفارش‌ها، جزئیات سفارش، اقلام خریداری‌شده، آدرس‌ها و ویرایش مشخصات
- اخیراً مشاهده‌شده‌ها
- کش صفحه اصلی و حالت Retry در قطع اینترنت
- صفحه «وضعیت اتصال اپ» برای بررسی WooCommerce، OTP، خرید مهمان و App Bridge
- انتقال یک‌بارمصرف سبد به Checkout اصلی WooCommerce
- پشتیبانی واتساپ
- هیچ WooCommerce Consumer Secret، IPPanel API Key یا Secret درگاه داخل اپ ذخیره نمی‌شود

## اصلاحات امنیتی 2.2
- اگر خرید مهمان در WooCommerce خاموش باشد، اپ قبل از پرداخت از کاربر می‌خواهد وارد شود.
- قیمت، موجودی، هزینه ارسال و مبلغ نهایی در Checkout سایت دوباره محاسبه می‌شوند.
- App Bridge 1.2 توکن موقت Checkout را بعد از انتقال سبد از URL حذف می‌کند.
- نشست وب ساخته‌شده از اپ Persistent نیست.
- درخواست ساخت Checkout Session Rate Limit دارد.
- توکن‌های منقضی App Bridge روزانه پاک‌سازی می‌شوند.

## افزونه‌های لازم روی سایت
1. `BabyLife Account Pro 1.2.2` یا جدیدتر
2. `BabyLife App Bridge 1.2.0`
3. WooCommerce فعال

## ساخت پروژه
Flutter SDK نصب باشد. در ریشه همین پوشه اجرا کنید:

```bash
flutter create --platforms=android,ios --org com.babylifeshiraz .
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter analyze
flutter run
```

ساخت Android Release:

```bash
flutter build apk --release
flutter build appbundle --release
```

ساخت iOS فقط روی macOS:

```bash
flutter build ipa --release
```

راهنمای مرحله‌به‌مرحله نصب و تست در فایل `INSTALL_AND_TEST_FA.md` قرار دارد.
