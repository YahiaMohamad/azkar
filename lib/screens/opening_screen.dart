import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/brand.dart';

/// The first moment after the app is tapped: the mark, the name and the verse
/// it comes from. The mark sits where Android's splash left it, so only the
/// words seem to arrive.
class OpeningScreen extends StatelessWidget {
  const OpeningScreen({super.key, required this.onDone});

  static const stay = Duration(milliseconds: 2000);

  /// Makes our mark as wide as the one in the Android 12 splash.
  static const markSize = 139.0;

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: _pine,
    ),
    child: Theme(
      data: AppTheme.dark,
      child: GestureDetector(
        onTap: onDone,
        child: Material(
          color: _pine,
          child: LayoutBuilder(
            builder: (context, box) {
              final middle = box.maxHeight / 2;
              return Stack(
                children: [
                  const Center(
                    child: NoonMark(
                      size: markSize,
                      bowl: Color(0xFFF4EDDD),
                      dot: Color(0xFFE9A55B),
                    ),
                  ),
                  Positioned(
                    top: middle + 52,
                    bottom: 24,
                    left: 24,
                    right: 24,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 500),
                      builder: (_, t, child) =>
                          Opacity(opacity: t, child: child),
                      child: const Align(
                        alignment: Alignment.topCenter,
                        // Smaller rather than cut, at large text.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Wordmark(size: 34, color: Color(0xFFF4EDDD)),
                              SizedBox(height: 12),
                              NameVerse(size: 22),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  static const _pine = Color(0xFF173A35);
}
