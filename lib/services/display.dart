/// Display-time cleanup. The bundled JSON is never modified; everything here
/// only changes how it is shown.
library;

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String ar(Object n) => n.toString().replaceAllMapped(
  RegExp(r'[0-9]'),
  (m) => _arabicDigits[int.parse(m[0]!)],
);

/// Counted noun for adhkar: ذكر واحد / ذكرين / ٣ أذكار / ١١ ذكر.
String adhkar(int n) {
  if (n == 1) return 'ذكر واحد';
  if (n == 2) return 'ذكرين';
  if (n >= 3 && n <= 10) return '${ar(n)} أذكار';
  return '${ar(n)} ذكر';
}

String times(int n) {
  if (n == 1) return 'مرة واحدة';
  if (n == 2) return 'مرتين';
  if (n >= 3 && n <= 10) return '${ar(n)} مرات';
  return '${ar(n)} مرة';
}

String minutes(int n) {
  if (n <= 1) return 'دقيقة';
  if (n == 2) return 'دقيقتين';
  if (n <= 10) return '${ar(n)} دقايق';
  return '${ar(n)} دقيقة';
}

const _shortTitles = <int, String>{
  1: 'أذكار الصباح',
  2: 'أذكار المساء',
  3: 'التسبيح',
  4: 'دخول البيت والخروج منه',
  5: 'عند سماع الأذان',
  6: 'المسجد',
  7: 'دخول الخلاء والخروج منه',
  9: 'بعد الصلاة',
  10: 'الوضوء',
  11: 'قبل النوم',
  12: 'عند الاستيقاظ',
  13: 'الطعام والشراب والضيف',
  14: 'أذكار متفرقة',
  15: 'أدعية من القرآن',
  16: 'دعاء ختم القرآن',
  17: 'الحج والعمرة',
  18: 'فضل الدعاء',
  19: 'فضل الذكر',
  20: 'جوامع الدعاء',
  21: 'أدعية النبي ﷺ',
  22: 'في الصلاة',
  23: 'فضائل القرآن',
  24: 'فضائل السور',
  25: 'أسماء الله الحسنى',
  26: 'الرقية الشرعية',
  27: 'الدعاء للميت',
  28: 'أدعية الأنبياء',
};

String shortTitle(int categoryId, String fallback) =>
    _shortTitles[categoryId] ?? fallback;

/// A dhikr ready for the screen: the text, plus a small reference line.
class DisplayText {
  const DisplayText(this.body, this.reference);
  final String body;
  final String? reference;
}

final _gluedBasmala = RegExp('(حِيمِ)(?=[\u0621-\u064A\u0671])');
final _trailingRef = RegExp(r'\s*\[([^\[\]]*[0-9][^\[\]]*)\]\s*([.،؛]*)\s*$');
final _inlineRef = RegExp(r'\[([^\[\]]*[0-9][^\[\]]*)\]');
final _marks = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]');

String stripMarks(String s) => s.replaceAll(_marks, '');

/// «الْبَقَرَةُ - 201» → «البقرة ٢٠١».
String _reference(String raw) {
  final out = StringBuffer();
  for (final part in stripMarks(raw).split(' - ')) {
    final p = part.trim();
    if (p.isEmpty) continue;
    if (out.isNotEmpty) {
      final number = RegExp(r'^[0-9]').hasMatch(p);
      final afterNumber = RegExp(r'[0-9]$').hasMatch(out.toString());
      out.write(number ? (afterNumber ? '–' : ' ') : ' · ');
    }
    out.write(p);
  }
  return ar(out.toString());
}

DisplayText displayText(String text) {
  var body = text
      .replaceAll('\u2060', '')
      .replaceAllMapped(_gluedBasmala, (m) => '${m[1]}\n');
  String? reference;
  final m = _trailingRef.firstMatch(body);
  if (m != null) {
    reference = _reference(m[1]!);
    final punct = m[2]!;
    body = body.substring(0, m.start).trimRight();
    if (punct.isNotEmpty && !RegExp(r'[.،؛؟!»}﴾]$').hasMatch(body)) {
      body = '$body$punct';
    }
  }
  body = body.replaceAllMapped(_inlineRef, (m) => '[${_reference(m[1]!)}]');
  return DisplayText(ar(body), reference);
}

/// The virtue note split into an explanation and a list of sources.
class Fadl {
  const Fadl(this.body, this.sources);
  final String body;
  final List<String> sources;
}

const _webMarker = '(فتح الموقع في نافذة جديدة)';
const _missingMarker = '· غير متاح في مكتبتنا';
const _headings = [
  'تفصيل في اللفظ أو الثبوت',
  'ورد في ذكر الصباح',
  'ورد في ذكر المساء',
];
// A scholar's answer about the basmala that was attached to Ayat al-Kursi by
// mistake in the source material.
const _unrelatedPreamble = 'هَلْ مِنَ الْوَاجِبِ أَنْ يَبْدَأَ';
final _sourceStart = RegExp(
  r'(?<![\u0621-\u064A])(القرآن الكريم|صحيح البخاري|صحيح مسلم|صحيح ابن|سنن |السنن |جامع الترمذي|مسند |المستدرك|المعجم|موطأ|شعب الإيمان|مصنف |الدعاء للطبراني|عمل اليوم|الأدب المفرد|مراجع الشرح)',
);

String _cleanNote(String s) => ar(
  s
      // "(ضعيف / weak)" keeps only the Arabic half.
      .replaceAll(RegExp(r" ?/ ?[A-Za-z][A-Za-z ’';\-]*"), '')
      // "(local edition 2655)", "(654 local Arabic numbering)"
      .replaceAll(
        RegExp(r" ?\([0-9 ]*[A-Za-z][A-Za-z0-9 ’';\-]{2,}[0-9 ]*\)"),
        '',
      )
      // hadith numbers such as 597a, 963a–b, 763g
      .replaceAllMapped(
        RegExp(r'([0-9٠-٩])[a-z](?:[–-][a-z])?(?![A-Za-z])'),
        (m) => m[1]!,
      )
      .replaceAll(RegExp(r'[ \t]{2,}'), ' '),
).trim();

Fadl parseFadl(String raw) {
  var preamble = '';
  var rest = raw;
  final at = raw.indexOf('تخريج الذكر');
  if (at >= 0) {
    preamble = raw.substring(0, at).trim();
    rest = raw.substring(at + 'تخريج الذكر'.length).trim();
  }
  if (preamble.startsWith(_unrelatedPreamble)) preamble = '';
  for (final h in _headings) {
    if (rest.startsWith(h)) rest = rest.substring(h.length).trim();
  }

  final marked = rest.contains(_webMarker) || rest.contains(_missingMarker);
  final parts = rest
      .split(
        RegExp('${RegExp.escape(_webMarker)}|${RegExp.escape(_missingMarker)}'),
      )
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  var body = parts.isEmpty ? '' : parts.first;
  final sources = <String>[];
  if (marked) {
    // The first source is glued to the end of the explanation.
    final starts = _sourceStart.allMatches(body).toList();
    Match? cut;
    for (final s in starts.reversed) {
      final before = body.substring(0, s.start).trimRight();
      if (before.isEmpty || RegExp(r'[.؟!»\)]$').hasMatch(before)) {
        cut = s;
        break;
      }
    }
    cut ??= starts.isEmpty ? null : starts.last;
    if (cut != null) {
      sources.add(body.substring(cut.start));
      body = body.substring(0, cut.start);
    }
    sources.addAll(parts.skip(1));
  }

  // Rejoin fragments that a marker split off from the previous source.
  final joined = <String>[];
  for (final s in sources) {
    if (joined.isNotEmpty && s.startsWith(')')) {
      joined.last = '${joined.last.trimRight()}${s.trim()}';
    } else if (joined.isNotEmpty && s.startsWith('·')) {
      joined.last = '${joined.last}، ${s.substring(1).trim()}';
    } else {
      joined.add(s);
    }
  }

  final full = [preamble, body.trim()].where((s) => s.isNotEmpty).join('\n\n');
  return Fadl(
    _cleanNote(full),
    joined
        .map((s) => _cleanNote(s.replaceFirst('مراجع الشرح', '')))
        .where((s) => s.isNotEmpty)
        .toList(),
  );
}

/// Text normalised for searching: no marks, unified letter forms.
String searchKey(String s) => stripMarks(s)
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll('ـ', '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
