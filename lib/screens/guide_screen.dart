import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  static const Color deepGreen = Color(0xFF1E5631);
  static const Color tomatoOrange = Color(0xFFE9622B);
  static const Color softGreenBg = Color(0xFFEFF6EF);

  String _searchQuery = '';

  final List<_DiseaseInfo> _diseases = const [
    _DiseaseInfo(
      name: 'Early Blight',
      icon: Icons.spa_outlined,
      symptoms: 'Dark brown spots with concentric rings, usually starting on '
          'older, lower leaves. Spots may have a yellow halo around them.',
      causes: 'Caused by the fungus Alternaria solani. Spreads faster in warm, '
          'humid conditions and through splashing water or wind-blown spores.',
      prevention: 'Rotate crops, avoid overhead watering, remove infected leaves '
          'early, and space plants for good airflow.',
    ),
    _DiseaseInfo(
      name: 'Late Blight',
      icon: Icons.water_drop_outlined,
      symptoms: 'Large, irregular greenish-black patches on leaves, often with '
          'a white fuzzy mold on the underside in humid weather. Can spread to stems and fruit.',
      causes: 'Caused by the water mold Phytophthora infestans. Thrives in cool, '
          'wet conditions and can devastate a crop within days.',
      prevention: 'Use resistant varieties, avoid wetting foliage, destroy infected '
          'plants immediately, and apply fungicide preventively in high-risk seasons.',
    ),
    _DiseaseInfo(
      name: 'Leaf Mold',
      icon: Icons.grain_outlined,
      symptoms: 'Pale green or yellow spots on upper leaf surfaces, with olive-green '
          'to grayish-purple fuzzy mold forming underneath.',
      causes: 'Caused by the fungus Passalora fulva. Common in greenhouses and '
          'humid environments with poor ventilation.',
      prevention: 'Improve air circulation, reduce humidity, avoid overhead watering, '
          'and remove affected leaves promptly.',
    ),
    _DiseaseInfo(
      name: 'Septoria Leaf Spot',
      icon: Icons.blur_circular_outlined,
      symptoms: 'Small, circular spots with dark borders and light gray or tan centers, '
          'usually appearing first on lower leaves.',
      causes: 'Caused by the fungus Septoria lycopersici. Spreads via splashing water '
          'and can persist in soil and plant debris.',
      prevention: 'Mulch around plants, water at the base, rotate crops yearly, and '
          'clear away plant debris after harvest.',
    ),
    _DiseaseInfo(
      name: 'Bacterial Spot',
      icon: Icons.scatter_plot_outlined,
      symptoms: 'Small, water-soaked spots on leaves and fruit that turn dark brown '
          'and may develop a yellow halo. Fruit spots can look scabby.',
      causes: 'Caused by Xanthomonas bacteria. Spreads through water splash, '
          'contaminated tools, and infected seed.',
      prevention: 'Use certified disease-free seed, avoid working with wet plants, '
          'disinfect tools, and rotate crops.',
    ),
    _DiseaseInfo(
      name: 'Healthy Leaf',
      icon: Icons.check_circle_outline,
      symptoms: 'Uniform green color, no spots, discoloration, curling, or wilting. '
          'Firm texture and normal growth.',
      causes: 'No disease present — this is what a well-cared-for tomato leaf looks like.',
      prevention: 'Keep up consistent watering, good airflow, and regular monitoring '
          'to catch problems early.',
    ),
  ];

  List<_DiseaseInfo> get _filteredDiseases {
    if (_searchQuery.isEmpty) return _diseases;
    return _diseases
        .where((d) => d.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Disease Guide',
          style: GoogleFonts.sora(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: deepGreen,
          ),
        ),
        iconTheme: const IconThemeData(color: deepGreen),
      ),
      body: Column(
        children: [
          // Intro + search
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Learn to recognize common tomato leaf conditions, what causes '
                  'them, and how to prevent them from spreading.',
                  style: GoogleFonts.sora(
                    fontSize: 13,
                    height: 1.5,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (value) => setState(() => _searchQuery = value),
                  style: GoogleFonts.sora(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search diseases...',
                    hintStyle: GoogleFonts.sora(
                      fontSize: 14,
                      color: Colors.grey.shade400,
                    ),
                    prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 20),
                    filled: true,
                    fillColor: softGreenBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Disease list
          Expanded(
            child: _filteredDiseases.isEmpty
                ? Center(
                    child: Text(
                      'No matches found',
                      style: GoogleFonts.sora(color: Colors.grey.shade500),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: _filteredDiseases.length,
                    itemBuilder: (context, index) {
                      return _DiseaseCard(disease: _filteredDiseases[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DiseaseInfo {
  final String name;
  final IconData icon;
  final String symptoms;
  final String causes;
  final String prevention;

  const _DiseaseInfo({
    required this.name,
    required this.icon,
    required this.symptoms,
    required this.causes,
    required this.prevention,
  });
}

class _DiseaseCard extends StatefulWidget {
  final _DiseaseInfo disease;

  const _DiseaseCard({required this.disease});

  @override
  State<_DiseaseCard> createState() => _DiseaseCardState();
}

class _DiseaseCardState extends State<_DiseaseCard> {
  static const Color deepGreen = Color(0xFF1E5631);
  static const Color tomatoOrange = Color(0xFFE9622B);

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.disease;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tomatoOrange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(d.icon, size: 20, color: tomatoOrange),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      d.name,
                      style: GoogleFonts.sora(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState:
                _expanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoBlock('Symptoms', d.symptoms),
                  const SizedBox(height: 12),
                  _infoBlock('Causes', d.causes),
                  const SizedBox(height: 12),
                  _infoBlock('Prevention', d.prevention),
                ],
              ),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _infoBlock(String label, String text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.sora(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: deepGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: GoogleFonts.sora(
            fontSize: 13,
            height: 1.5,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }
}