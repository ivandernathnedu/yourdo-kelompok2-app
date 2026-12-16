import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Splash screen ala Twitter: menampilkan logo teks "YourDo",
/// lalu animasi zoom-in + fade-out sebelum masuk ke halaman Login/Sign Up.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onComplete,
    this.holdDuration = const Duration(milliseconds: 700),
    this.zoomDuration = const Duration(milliseconds: 450),
  });

  final VoidCallback onComplete;
  final Duration holdDuration;
  final Duration zoomDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.zoomDuration,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 5.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInExpo),
    );
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
      ),
    );

    _startSequence();
  }

  Future<void> _startSequence() async {
    await Future<void>.delayed(widget.holdDuration);
    if (!mounted) return;
    await _controller.forward();
    if (!mounted) return;
    widget.onComplete();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: child,
              ),
            );
          },
          child: Text(
            'YourDo',
            style: AppTextStyles.pageInstruction.copyWith(
              fontSize: 42,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
