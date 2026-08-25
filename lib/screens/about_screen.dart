import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const Color deepGreen = Color(0xFF1E5631);
  static const Color tomatoOrange = Color(0xFFE9622B);
  static const Color softGreenBg = Color(0xFFEFF6EF);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'About Tomatic',
          style: GoogleFonts.sora(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: deepGreen,
          ),
        ),
        iconTheme: const IconThemeData(color: deepGreen),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo / hero icon
            Center(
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
                    color: deepGreen,
                  ),
                ),
              ],
            ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'AI-powered tomato disease detection',
                style: GoogleFonts.sora(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 32),

            _sectionTitle('Our mission'),
            const SizedBox(height: 10),
            _bodyText(
              'Tomatic helps farmers and gardeners identify tomato plant diseases '
              'early, using AI-powered image analysis. By spotting problems before '
              'they spread, growers can act quickly, reduce crop loss, and protect '
              'their harvest.',
            ),

            const SizedBox(height: 28),

            _sectionTitle('How it works'),
            const SizedBox(height: 14),
            _howItWorksStep(
              icon: Icons.camera_alt_outlined,
              title: 'Capture or upload',
              description: 'Take a photo of a tomato leaf or upload one from your gallery.',
            ),
            _howItWorksStep(
              icon: Icons.biotech_outlined,
              title: 'AI analysis',
              description: 'Our model scans the image and compares it against known disease patterns.',
            ),
            _howItWorksStep(
              icon: Icons.fact_check_outlined,
              title: 'Get results',
              description: 'Receive a diagnosis with confidence level and recommended next steps.',
              isLast: true,
            ),

            const SizedBox(height: 28),

            _sectionTitle('Why it matters'),
            const SizedBox(height: 10),
            _bodyText(
              'Tomato crops are highly vulnerable to diseases like early blight, '
              'late blight, and leaf mold — conditions that can spread fast and '
              'devastate yields if caught too late. Tomatic puts early detection '
              'directly in growers\' hands, no lab or expert required.',
            ),

            const SizedBox(height: 32),

            Center(
              child: Text(
                'Version 1.0.0',
                style: GoogleFonts.sora(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: GoogleFonts.sora(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: deepGreen,
      ),
    );
  }

  Widget _bodyText(String text) {
    return Text(
      text,
      style: GoogleFonts.sora(
        fontSize: 14,
        height: 1.6,
        color: Colors.grey.shade700,
      ),
    );
  }

  Widget _howItWorksStep({
    required IconData icon,
    required String title,
    required String description,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tomatoOrange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: tomatoOrange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.sora(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: GoogleFonts.sora(
                    fontSize: 13,
                    height: 1.5,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}