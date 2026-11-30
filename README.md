# أذكار

تطبيق أندرويد صغير: الأذكار والأدعية (27 باب، 320 ذكر) كلها جوه التطبيق وبتشتغل
من غير إنترنت. كل ذكر عليه عدّاد تكرار (زرار «سبّح») وتحته «الفضل والتخريج».

شاشة واحدة بس: قائمة الأبواب، ومنها صفحة كل باب. عربي ومن اليمين للشمال دايمًا،
والوضع الفاتح/الداكن ماشي على إعداد الموبايل. مفيش أي أذونات، ولا إنترنت، ولا إعدادات.

> مواقيت الصلاة والأذان بقوا تطبيق تاني منفصل.

## بيانات الأذكار (لازم قبل أول بناء)

النصوص لازم تكون هي نفسها حرفيًا من مجموعة IslamBook، بالتشكيل وبعلامات الوقف،
ومينفعش تتكتب من الذاكرة ولا تتعاد صياغتها. مكانها `assets/azkar/`:
`index.json` و27 ملف هم `azkar_1.json` لحد `azkar_28.json` (مفيش `azkar_8`).

أسهل طريقة: لو التطبيق القديم لسه على موبايلك، طلّع ملف الـ APK بتاعه (بأي
APK extractor) وشغّل:

```bash
python3 tools/import_from_apk.py old-azkar.apk
```

الأمر ده بينسخ الملفات زي ما هي بالظبط ويتأكد منها. وتقدر تتأكد في أي وقت بـ:

```bash
python3 tools/validate_azkar.py
```

لازم يطلع: 27 باب، 320 ذكر، 3101 تكرار، بنفس الترتيب والأرقام المكتوبة في المواصفات.
الـ GitHub Action بيقف ومبيبنيش لو البيانات ناقصة أو مختلفة.

## البناء

كل push بيبني الـ APK على GitHub Actions (Flutter 3.50.1، JDK 17)، وآخر نسخة
بتتنزل على طول من:

**https://github.com/YahiaMohamad/azkar/releases/download/latest/azkar.apk**

الـ workflow كمان:
- بيحمّل خطوط Cairo وAmiri مرة واحدة لو مش موجودة في الريبو (التطبيق نفسه عمره ما بيحمّل خط).
- بيكمّل ملفات أندرويد القياسية (أيقونة التطبيق، Gradle wrapper) بـ `flutter create`.
- بيعمل الـ golden tests (أول مرة بيولّد الصور).

### التوقيع (عشان التحديث يركب فوق النسخة القديمة)

لازم نفس المفتاح كل مرة: alias اسمه `azkar`،
والـ subject `CN=Azkar App, OU=Personal, O=Yahia Mohamad, L=Cairo, ST=Cairo, C=EG`.
حط في **Settings → Secrets → Actions** اتنين secrets:

- `KEYSTORE_BASE64`: ناتج `base64 -w0 azkar.jks`
- `KEYSTORE_PASSWORD`: الباسورد (نفسه للـ store وللـ key)

من غيرهم الـ APK بيتوقّع بمفتاح debug ومش هيركب فوق النسخة المتسطّبة.

## محليًا

```bash
bash tools/fetch_fonts.sh
flutter create --platforms android --project-name salah_path --org com.salahpath.app .
rm -f test/widget_test.dart
flutter pub get && flutter analyze && flutter test
flutter build apk --release --split-per-abi
```
