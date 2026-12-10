import 'package:flutter/material.dart';

/// Shown in place of a widget that failed to build.
///
/// Exists because a white screen is the worst possible failure: it says nothing,
/// and in release there is no red error screen to explain it. This renders the
/// exception text on a plain dark panel so a boot failure is *readable on the
/// device* instead of looking like a slow launch.
///
/// It deliberately does **not** use the design system. It has to render when the
/// thing that broke might be the design system itself, so the colours are
/// hardcoded — the one justified exception to the token rule, and the reason this
/// widget has no dependencies beyond `material`.
class StartupErrorWidget extends StatelessWidget {
  const StartupErrorWidget({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1A0E10),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SafeArea(
            child: Scrollbar(
              child: SingleChildScrollView(
                child: Text(
                  'Drift failed to start\n\n$message',
                  style: const TextStyle(
                    color: Color(0xFFFFB4B4),
                    fontSize: 13,
                    height: 1.45,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
