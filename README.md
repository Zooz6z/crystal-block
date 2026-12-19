# كريستال بلوك (Crystal Block) — Android APK Project

مشروع Flutter كامل وجاهز لتجميع ملف **APK** تلقائيًا عبر **GitHub Actions** أو **GitLab CI**.

## المميزات المدمجة
- **واجهات Liquid Glass حقيقية** بمكتبة `liquid_glass_widgets` (تأثير انكسار ضوئي حقيقي عبر Shaders وImpeller على 120Hz).
- **أيقونة 3D احترافية جاهزة** بكل مقاسات الأندرويد (`mipmap-mdpi` حتى `mipmap-xxxhdpi`) + أيقونات متجهة `lucide_icons_flutter`.
- **10 ملفات صوتية كريستالية حقيقية (`WAV 44.1kHz`)** مدمجة في `assets/audio/` وتشتغل بدون إنترنت وبزمن استجابة لحظي.
- **6 عوالم تتغير تلقائيًا** بعد كل مرحلة في مغامرة الجواهر أو كل موجة (500 نقطة) في الوضع الكلاسيكي.
- **شاشات كاملة**: شاشة تحميل (Splash)، شاشة بداية (Home)، شاشة انتظار وانتقال بين المراحل (Transition)، شاشة إيقاف مؤقت، وإحياء بإعلان مكافأة.
- **إعلانات Google AdMob مدمجة وجاهزة** (`Banner` + `Interstitial` كل مرحلتين + `Rewarded Video` للإحياء والأدوات) بمعرفات Google التجريبية الرسمية.

## طريقة استخراج الـ APK في 3 دقائق
1. فك ضغط الملف وارفعه على مستودع جديد في **GitHub** أو **GitLab**.
2. هيبدأ التجميع التلقائي فورًا (من تبويب **Actions** في GitHub أو **Build → Pipelines** في GitLab).
3. بعد ~3 دقائق نزّل ملف **`app-release.apk`** من الـ Artifacts وثبته مباشرة على موبايلك.

## تفعيل إعلاناتك الحقيقية قبل النشر على Google Play
1. عدّل المعرفات في `lib/config/ad_config.dart` واجعل `useTestAds = false`.
2. استبدل `com.google.android.gms.ads.APPLICATION_ID` في `android_overrides/AndroidManifest.xml` بمعرف تطبيقك من AdMob.
