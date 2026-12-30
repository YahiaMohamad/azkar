import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/account.dart';
import '../services/insider.dart';
import '../services/platform.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';

/// «ابعت رأيك أو مشكلة». Anonymous unless the person adds an email.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, this.screenshot});

  /// The screen the person came from. Added only if they ask for it.
  final Future<Uint8List?>? screenshot;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _text = TextEditingController();
  final _email = TextEditingController();
  String _type = 'problem';
  String _image = '';
  bool _withEmail = false, _picking = false, _done = false, _failed = false;

  @override
  void initState() {
    super.initState();
    _text.text = Store.instance.feedbackDraft;
    _text.addListener(() {
      Store.instance.feedbackDraft = _text.text;
      setState(() {});
    });
    widget.screenshot?.then((png) {
      if (mounted) setState(() => _screen = png);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _picking = true);
    final image = await Native.pickImage();
    if (!mounted) return;
    setState(() {
      _picking = false;
      if (image != null) _image = image;
    });
  }

  Uint8List? _screen;
  bool _screenFailed = false;

  Future<void> _addScreen() async {
    setState(() {
      _picking = true;
      _screenFailed = false;
    });
    final image = await Native.toJpeg(_screen!);
    if (!mounted) return;
    setState(() {
      _picking = false;
      _screenFailed = image == null;
      if (image != null) _image = image;
    });
  }

  void _send() {
    final account = Account.instance;
    final ok = Insider.instance.feedback(
      type: _type,
      text: _text.text.trim(),
      email: account.signedIn
          ? (_withEmail ? account.email : '')
          : _email.text.trim(),
      image: _image,
    );
    if (ok) Store.instance.feedbackDraft = '';
    setState(() {
      _done = ok;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final account = Account.instance;
    final muted = TextStyle(fontSize: 14, color: c.muted);
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('ابعت رأيك أو مشكلة')),
      body: SafeArea(
        child: _done
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'وصلنا، شكرًا',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('تمام'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (value, label) in const [
                        ('problem', 'مشكلة'),
                        ('idea', 'اقتراح'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _type == value,
                          onSelected: (_) => setState(() => _type = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _text,
                    minLines: 4,
                    maxLines: 10,
                    maxLength: 4000,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      counterText: '',
                      hintText: _type == 'problem'
                          ? 'إيه اللي حصل؟'
                          : 'نفسك في إيه؟',
                    ),
                  ),
                  if (_image.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Stack(
                        alignment: AlignmentDirectional.topEnd,
                        children: [
                          Center(
                            child: Image.memory(
                              base64Decode(_image),
                              height: 220,
                              gaplessPlayback: true,
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'شيل الصورة',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() => _image = ''),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    if (_screen != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: _picking ? null : _addScreen,
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: const Text('ضيف صورة الشاشة اللي كنت فيها'),
                        ),
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _picking ? null : _pick,
                        child: const Text('ضيف صورة من الموبايل'),
                      ),
                    ),
                    if (_screenFailed)
                      Text(
                        'الصورة ماتضافتش. جرّب تاني.',
                        style: TextStyle(fontSize: 14, color: c.error),
                      ),
                  ],
                  if (account.signedIn) ...[
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _withEmail,
                      onChanged: (v) => setState(() => _withEmail = v ?? false),
                      title: Text(
                        'ابعتها بإيميلي (${account.email}) عشان تردّوا عليا',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    if (!_withEmail)
                      Text(
                        'من غير العلامة هتوصلنا من غير ما نعرف انت مين.',
                        style: muted,
                      ),
                  ] else
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        counterText: '',
                        labelText: 'إيميلك لو عايز نرد (اختياري)',
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _text.text.trim().isEmpty ? null : _send,
                    child: const Text('ابعت'),
                  ),
                  if (_failed)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'مقدرناش نحفظ الرسالة. جرّب تاني.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: c.error),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
