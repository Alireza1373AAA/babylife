# گزارش بازبینی قبل از انتشار — BabyLife App 2.2.0

## موارد بررسی‌شده
- ساختار pubspec و dependencyها
- وجود App Icon و Logo با ابعاد 1024×1024
- عدم وجود API Key IPPanel، WooCommerce Secret یا Pattern خصوصی داخل سورس اپ
- تطبیق endpointهای Flutter با routeهای App Bridge
- بررسی PHP Syntax افزونه App Bridge
- بررسی منطق OTP چهاررقمی، Secure Storage و Wishlist Sync
- بررسی محصول ساده/متغیر، سبد محلی و انتقال سبد به Checkout
- بررسی خرید مهمان و حالت الزام ورود
- بررسی کش Home و Retry هنگام قطع ارتباط

## اصلاحات اعمال‌شده در 2.2
1. Health Check داخل خود اپ.
2. اگر Guest Checkout خاموش باشد، پرداخت بدون ورود ادامه پیدا نمی‌کند.
3. نمایش توضیح روشن درباره محاسبه نهایی قیمت/ارسال در Checkout.
4. Rate Limit برای ساخت Checkout Session در Bridge.
5. توکن یک‌بارمصرف Checkout پس از مصرف از URL حذف می‌شود.
6. ورود وب حاصل از App Checkout به صورت Persistent ذخیره نمی‌شود.
7. توکن‌های منقضی App Bridge به صورت دوره‌ای پاک می‌شوند.
8. هدر noindex روی REST اختصاصی اپ اضافه شده است.

## موردی که برای انتشار عمومی هنوز لازم است
- Build واقعی Flutter و اجرای `flutter analyze` در محیط دارای Flutter SDK.
- تست روی حداقل یک گوشی Android واقعی.
- Signing Key نهایی Android.
- Privacy Policy برای انتشار Store.
- اگر Push Notification لازم باشد، پروژه Firebase جداگانه باید ساخته شود؛ هیچ Credential فرضی داخل این نسخه قرار داده نشده است.
