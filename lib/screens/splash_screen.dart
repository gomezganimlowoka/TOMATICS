import 'package:flutter/material.dart';
// import '../core/constants/app_colors.dart';
// import '../core/constants/app_constants.dart';
// import '../core/constants/app_text_styles.dart';
import '../services/tflite_service.dart';
import 'landing_screen.dart';

/// First screen shown on launch. Plays a short fade + scale animation on the
/// app icon/name while the TFLite model is preloaded in the background, then
/// pushes into the LandingScreen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    );

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: const Interval(0, 0.7, curve: Curves.easeOut));
    _scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _controller.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Load the model and hold the splash for a minimum comfortable duration,
    // whichever takes longer — avoids a flash if the model loads instantly.
    final results = await Future.wait([
      TfliteService.instance.loadModel(),
      Future.delayed(const Duration(milliseconds: 4800)),
    ]);

    final modelLoaded = results.first as bool;
    if (!modelLoaded) {
      // Non-fatal: the Prediction screen will retry loading the model.
      debugPrint('Tomatic: model failed to preload on splash, will retry later.');
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => FadeTransition(
          opacity: animation,
          child: const LandingScreen(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 254, 253, 253), // deep green
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: Image.asset(
                    'assets/images/happy.png',
                    width: 120,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tomatic',
                  style: TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    color: Color.fromARGB(255, 80, 10, 10),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
