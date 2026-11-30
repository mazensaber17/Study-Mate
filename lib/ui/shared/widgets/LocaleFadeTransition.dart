import 'package:flutter/cupertino.dart';

/// Fades locale changes without replacing the navigator or its route stack.
class LocaleFadeTransition extends StatefulWidget {
  const LocaleFadeTransition({required this.locale, required this.child});

  final Locale locale;
  final Widget child;

  @override
  State<LocaleFadeTransition> createState() => _LocaleFadeTransitionState();
}

class _LocaleFadeTransitionState extends State<LocaleFadeTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Locale _previousLocale;

  @override
  void initState() {
    super.initState();
    _previousLocale = widget.locale;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant LocaleFadeTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locale != _previousLocale) {
      _previousLocale = widget.locale;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
      child: widget.child,
    );
  }
}
