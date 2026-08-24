import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_text_styles.dart';
import '../widgets/app_buttons.dart';
import 'home_screen.dart';

class _OnboardPage {
  final IconData? icon;
  final String? imagePath;
  final String title;
  final String description;
  const _OnboardPage({
    this.icon,
    this.imagePath,
    required this.title,
    required this.description,
  });
}

/// Introduces the app in 3 short swipeable pages before dropping the user
/// into the Home guide screen.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  final List<_OnboardPage> _pages = const [
    _OnboardPage(
      imagePath: 'assets/images/Camera.png',
      icon: Icons.camera_alt_outlined,
      title: 'Snap a photo of any leaf',
      description:
          'Use your camera or pick an existing photo of a tomato plant leaf to get started.',
    ),
    _OnboardPage(
      imagePath: 'assets/images/AI.png',
      icon: Icons.smart_toy_outlined,
      title: 'On-device AI detection',
      description:
          'A lightweight model analyzes the leaf right on your phone — fast, and works offline.',
    ),
    _OnboardPage(
      imagePath: 'assets/images/result.png',
      icon: Icons.check_circle_outline_rounded,
      title: 'Get a clear diagnosis',
      description:
          'See the likely disease along with its symptoms, cause, and how to manage it.',
    ),
  ];

  void _next() {
    if (_index == _pages.length - 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  void _skip() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: TextButton(
                  onPressed: _skip,
                  child: Text('Skip',
                      style: AppTextStyles.bodyMedium
                          .copyWith(fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spaceXl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: const BoxDecoration(
                            color: AppColors.mintGreen,
                            shape: BoxShape.circle,
                          ),
                          child: page.imagePath != null
                              ? Image.asset(page.imagePath!,
                                  fit: BoxFit.contain)
                              : Icon(page.icon,
                                  size: 56, color: AppColors.primaryGreen),
                        ),
                        const SizedBox(height: AppConstants.spaceXl),
                        Text(page.title,
                            style: AppTextStyles.h1,
                            textAlign: TextAlign.center),
                        const SizedBox(height: AppConstants.spaceSm),
                        Text(page.description,
                            style: AppTextStyles.bodyLarge,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryGreen : AppColors.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              child: PrimaryButton(
                label: isLast ? 'Get Started' : 'Next',
                icon: isLast ? Icons.arrow_forward_rounded : null,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
