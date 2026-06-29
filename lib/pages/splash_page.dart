import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _pulseController;
  late final AnimationController _floatController;

  late final Animation<double> _logoScale;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _subtitleFade;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.1).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.1, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40,
      ),
    ]).animate(_mainController);

    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: Curves.easeOutQuart,
    ));

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.4, 0.8, curve: Curves.easeOut),
    ));

    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    ));

    _pulse = Tween<double>(begin: 1.0, end: 1.4).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _start();
  }

  Future<void> _start() async {
    _mainController.forward();
    await Future.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          _buildAnimatedBackground(),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildAnimatedLogo(),
                const SizedBox(height: 32),
                _buildTextContent(),
                const SizedBox(height: 48),
                _buildLoadingIndicator(),
              ],
            ),
          ),
          _buildFooterVersion(),
        ],
      ),
    );
  }

  Widget _buildAnimatedLogo() {
    return ScaleTransition(
      scale: _logoScale,
      child: SlideTransition(
        position: _logoSlide,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                width: 120 * _pulse.value,
                height: 120 * _pulse.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF3F51B5).withOpacity(0.15 * (1.5 - _pulse.value)),
                ),
              ),
            ),
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3F51B5), Color(0xFF5C6BC0)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3F51B5).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                size: 48,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextContent() {
    return Column(
      children: [
        FadeTransition(
          opacity: _titleFade,
          child: const Text(
            '我的帳本',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FadeTransition(
          opacity: _subtitleFade,
          child: Text(
            '精確記錄 · 聰明理財',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              // ✅ 修正：Colors.slate 不存在，用 slate 類似色碼
              color: const Color(0xFF64748B).withOpacity(0.5), // slate-500 느낌
              letterSpacing: 4.0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingIndicator() {
    return FadeTransition(
      opacity: _subtitleFade,
      child: Column(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF3F51B5),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'INITIALIZING CITY...',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.indigo.withOpacity(0.4),
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, _) {
        return Stack(
          children: List.generate(8, (index) {
            final random = Random(index);
            final speed = 0.2 + random.nextDouble();
            final offset = sin(_floatController.value * 2 * pi * speed) * 20;

            final dx = random.nextDouble();
            final dy = random.nextDouble();

            return Positioned(
              left: (MediaQuery.of(context).size.width * dx) + offset,
              top: (MediaQuery.of(context).size.height * dy) - offset,
              child: Container(
                width: 40 + (index * 20.0),
                height: 40 + (index * 20.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE0E7FF).withOpacity(0.3),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildFooterVersion() {
    return Positioned(
      bottom: 40,
      left: 0,
      right: 0,
      child: FadeTransition(
        opacity: _subtitleFade,
        child: const Center(
          child: Text(
            'Version 2.0.1',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black12,
            ),
          ),
        ),
      ),
    );
  }
}
