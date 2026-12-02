import 'package:flutter/material.dart';

/// Window-level adaptation for tablets, foldables and resizable windows.
/// Layout comes only from the constraints it is given, never the device type:
/// - content avoids a fold/hinge (it uses the sub-screen the app starts on);
/// - on windows wider than [maxWidth] the content is centred at that width;
/// - [MediaQuery.size] reports the area the content really gets.
class AdaptiveFrame extends StatelessWidget {
  const AdaptiveFrame({super.key, required this.child, this.maxWidth});

  final Widget child;

  /// Widest content area; null leaves the width alone (board-style UIs scale
  /// to the box instead).
  final double? maxWidth;

  double _contentWidth(double available) {
    final cap = maxWidth;
    if (cap == null || available <= cap) return available;
    return cap;
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: DisplayFeatureSubScreen(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = Size(_contentWidth(box.maxWidth), box.maxHeight);
          return Align(
            child: SizedBox.fromSize(
              size: size,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(size: size),
                child: child,
              ),
            ),
          );
        },
      ),
    ),
  );
}
