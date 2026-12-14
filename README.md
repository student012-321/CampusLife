# CampusLife – تمرین دوم

مدیریت زندگی تحصیلی دانشجو با Flutter و Riverpod؛ کاملاً آفلاین، فارسی و انگلیسی، تم روشن و تاریک.

## اجرا

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

خروجی APK: `build\app\outputs\flutter-apk\app-release.apk`

فونت طرح (B Nazanin)، اگر روی ویندوز نصب است:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\use_bnazanin.ps1
```

## ساختار کد

- `lib/core`: رنگ و تایپوگرافی، ترجمه‌ها، تقویم شمسی
- `lib/data`: مدل‌ها، ذخیره‌سازی محلی، پشتیبان JSON، داده نمونه
- `lib/logic`: وضعیت‌ها، تداخل کلاس، برنامه‌ریزی یادآور
- `lib/providers`: مدیریت state
- `lib/ui`: صفحه‌ها، فرم‌ها، ویجت‌ها
- `android/.../Reminders.kt`: اعلان محلی بومی

## تغییرات نسبت به طرح و دلیل آن‌ها

1. **نام پکیج** `ir.sharif.mp.MP401110715`: اندروید اجازه نمی‌دهد بخشی از نام پکیج با رقم شروع شود.
2. **تاریخ‌ها** با تقویم شمسی واقعی محاسبه می‌شوند؛ «دوشنبه ۱۹ آبان ۱۴۰۵» در طرح درست نیست.
3. **اعداد** (تعداد درس و واحد) از داده محاسبه می‌شوند؛ اعداد طرح با کارت‌ها نمی‌خواند.
4. **افزوده‌ها** طبق سند معرفی: میانبرهای ثبت سریع و رویدادها در خانه، نمای ماه و فیلتر در تقویم، فرم‌های ثبت.
5. **ذخیره‌سازی** با JSON به‌جای Drift (سند دیتابیس «پیشنهادی» است).
6. **فونت** Vazirmatn، تا وقتی اسکریپت B Nazanin اجرا نشده باشد.
