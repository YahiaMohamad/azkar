import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../screens/feedback_screen.dart';
import '../services/insider.dart';

/// Wraps the whole app, so a feedback can carry the screen the person was on.
final screenBoundary = GlobalKey();

/// The screen as it is right now, kept in memory only.
Future<Uint8List?>? _capture(BuildContext context) {
  final box = screenBoundary.currentContext?.findRenderObject();
  if (box is! RenderRepaintBoundary) return null;
  try {
    // Asked for before the next page is pushed, so it shows this one.
    final shot = box.toImage(
      pixelRatio: min(2, MediaQuery.devicePixelRatioOf(context)),
    );
    return shot
        .then((image) async {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          return data?.buffer.asUint8List();
        })
        .catchError((Object _) => null);
  } catch (_) {
    return null;
  }
}

void openFeedback(BuildContext context) {
  final shot = _capture(context);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          TrackScreen('feedback', child: FeedbackScreen(screenshot: shot)),
    ),
  );
}

/// 💬, in the same place on every screen.
class FeedbackButton extends StatelessWidget {
  const FeedbackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'ابعت رأيك أو مشكلة',
    icon: const Icon(Icons.chat_bubble_outline),
    onPressed: () => openFeedback(context),
  );
}
