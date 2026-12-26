# طمأنينة

تطبيق أندرويد للأذكار والأدعية (27 باب، 320 ذكر)، كلها جوه التطبيق وشغالة من غير نت.

**نزّل آخر إصدار:** [tumaanina.apk](https://github.com/YahiaMohamad/azkar/releases/latest/download/tumaanina.apk)، وبعد كده بيتحدّث من جوه التطبيق.

## اللي فيه

- ذكر واحد على الشاشة، تعدّه بالضغط، وبينقلك للي بعده لوحده.
- بيفتكر وصلت لفين لحد آخر اليوم (اليوم بيبدأ 3 الفجر).
- الرئيسية حسب الوقت: صباح، ومساء، ونوم.
- بحث، ونسخ ومشاركة، و5 أحجام خط، ووضع ليلي.
- تذكير اختياري، وويدجت، واختصارات على الأيقونة.
- النت للتحديث بس.

> الأذان ومواقيت الصلاة في تطبيق «ميقات».

## بيانات الأذكار

`assets/azkar/` منقولة بالبايت من مجموعة IslamBook ومبتتعدّلش. `tools/validate_azkar.py`
بيوقف البناء لو اتغيّرت، و`tools/import_from_apk.py` بيطلّعها من APK قديم.

أي تنضيف (فصل البسملة، وشيل بقايا الويب والإنجليزي من «فضله ومصدره»، والأرقام العربية)
بيحصل وقت العرض بس، في `lib/services/display.dart`.

## النشر

كل push بيختبر ويبني APK واحد موقّع. **النشر للناس** بيحصل بس لو رسالة الـ commit
بدأت بـ `release:`، والكلام اللي بيظهر في التحديث من `release-notes.txt`.
الإصدار بيبقى `build-N` ومعاه `latest.json` اللي التطبيق بيقراه.

`versionCode` = 3000 + رقم التشغيل، فزوّد `version` في `pubspec.yaml` للاسم بس.

أسرار الريبو المطلوبة: `KEYSTORE_BASE64` و`KEYSTORE_PASSWORD` (alias اسمه `azkar`).
البناء على main بيقف لو مش موجودين، أو لو التوقيع طلع بمفتاح تاني.

## محليًا

```bash
flutter create --platforms android --project-name salah_path --org com.salahpath.app .
rm -f test/widget_test.dart
flutter analyze --no-fatal-infos && flutter test
SHOTS=1 flutter test --update-goldens   # صور الشاشات في test/shots
flutter build apk --release
```

## تطبيقاتنا التانية والدخول بجوجل

- الكتالوج بيتقري من ريبو `android-apps`، ومنه نسخة احتياطية في `assets/catalog/`.
- صور طمأنينة للكتالوج في `catalog-shots/`.
- الدخول بجوجل مستخبي لحد ما يتحط ملف `android/firebase.properties` (مش أسرار) وفيه:
  `apiKey`، `appId`، `projectId`، `webClientId`. ولازم بصمة SHA-1 لمفتاح التوقيع تتسجل في Firebase.
