import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Onboarding screen shown once on first launch.
/// User selects language and farmer type, then proceeds to the main app.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Selections
  String _selectedLang = 'English';
  String _selectedCrop = '';
  String _selectedDistrict = '';

  final List<_OnboardPage> _pages = const [
    _OnboardPage(
      title: 'Khush Amdeed — Welcome',
      subtitle: 'Your AI Farming Companion\nAnytime, Anywhere.',
      icon: Icons.agriculture,
      bg1: Color(0xFF1E5631),
      bg2: Color(0xFF4CAF50),
    ),
    _OnboardPage(
      title: 'Works Offline',
      subtitle: 'Rahbar keeps working even when\nthere is no internet signal.',
      icon: Icons.offline_bolt,
      bg1: Color(0xFF1565C0),
      bg2: Color(0xFF42A5F5),
    ),
    _OnboardPage(
      title: 'Your Farm, Your Data',
      subtitle: 'Diagnose diseases, track prices,\nmanage your Khata — all in one place.',
      icon: Icons.dashboard,
      bg1: Color(0xFF6A1B9A),
      bg2: Color(0xFFAB47BC),
    ),
  ];

  final List<String> _districts = [
    'Shopian', 'Pulwama', 'Anantnag', 'Sopore', 'Baramulla',
    'Srinagar', 'Pampore', 'Kulgam', 'Budgam', 'Kupwara',
    'Jammu', 'Rajouri', 'Poonch', 'Kathua',
  ];

  final List<Map<String, dynamic>> _languages = [
    {'code': 'English', 'label': 'English', 'sub': 'English'},
    {'code': 'Hindi', 'label': 'हिंदी', 'sub': 'Hindi'},
    {'code': 'Urdu', 'label': 'اردو', 'sub': 'Urdu'},
    {'code': 'Kashmiri', 'label': 'کٲشُر', 'sub': 'Kashmiri'},
  ];

  final List<Map<String, dynamic>> _cropTypes = [
    {'name': 'Apple', 'emoji': '🍎'},
    {'name': 'Saffron', 'emoji': '🌸'},
    {'name': 'Paddy', 'emoji': '🌾'},
    {'name': 'Walnut', 'emoji': '🫘'},
    {'name': 'Maize', 'emoji': '🌽'},
    {'name': 'Tomato', 'emoji': '🍅'},
    {'name': 'Cherry', 'emoji': '🍒'},
    {'name': 'Mixed', 'emoji': '🌱'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Page indicator ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length + 2, (i) {
                  final isActive = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive ? const Color(0xFF1E5631) : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),

            // ── Pages ──────────────────────────────────────────────────
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  // Pages 0-2: Feature highlights
                  ..._pages.map((page) => _buildFeaturePage(page)),
                  // Page 3: Language selection
                  _buildLanguagePage(),
                  // Page 4: Crop + District
                  _buildProfilePage(),
                ],
              ),
            ),

            // ── Bottom navigation ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    TextButton(
                      onPressed: () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: const Text('Back', style: TextStyle(color: Colors.grey)),
                    ),
                  const Spacer(),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E5631),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _currentPage < _pages.length + 1
                        ? () {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          }
                        : _finishOnboarding,
                    child: Text(
                      _currentPage < _pages.length + 1 ? 'Next →' : 'Start Rahbar 🌱',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Feature highlight page ────────────────────────────────────────────────
  Widget _buildFeaturePage(_OnboardPage page) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [page.bg1, page.bg2],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(page.icon, size: 80, color: Colors.white),
          const SizedBox(height: 28),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              page.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Language selection page ───────────────────────────────────────────────
  Widget _buildLanguagePage() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose your language',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Apni bhasha chuniye • زبان منتخب کریں',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          ...(_languages.map((lang) {
            final isSelected = _selectedLang == lang['code'];
            return GestureDetector(
              onTap: () => setState(() => _selectedLang = lang['code']),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E5631).withOpacity(0.08) : Colors.white,
                  border: Border.all(
                    color: isSelected ? const Color(0xFF1E5631) : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Text(lang['label']!, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang['label']!,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        Text(lang['sub']!, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                      ],
                    ),
                    const Spacer(),
                    if (isSelected)
                      const Icon(Icons.check_circle, color: Color(0xFF1E5631)),
                  ],
                ),
              ),
            );
          })),
        ],
      ),
    );
  }

  // ── Profile setup page ────────────────────────────────────────────────────
  Widget _buildProfilePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tell us about your farm',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'We\'ll customize advice just for you',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),

          // Primary crop
          const Text('Primary Crop', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _cropTypes.map((crop) {
              final isSelected = _selectedCrop == crop['name'];
              return GestureDetector(
                onTap: () => setState(() => _selectedCrop = crop['name']),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF1E5631) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF1E5631) : Colors.grey.shade300,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(crop['emoji']!, style: const TextStyle(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text(
                        crop['name']!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // District
          const Text('District', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedDistrict.isEmpty ? null : _selectedDistrict,
            hint: const Text('Select your district'),
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: const Icon(Icons.location_on_outlined),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            items: _districts.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
            onChanged: (val) => setState(() => _selectedDistrict = val ?? ''),
          ),
        ],
      ),
    );
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    await prefs.setString('selected_language', _selectedLang);
    if (_selectedCrop.isNotEmpty) {
      await prefs.setString('primary_crop', _selectedCrop);
    }
    if (_selectedDistrict.isNotEmpty) {
      await prefs.setString('district', _selectedDistrict);
    }
    widget.onComplete();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}

// ── Data model ────────────────────────────────────────────────────────────

class _OnboardPage {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color bg1;
  final Color bg2;

  const _OnboardPage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bg1,
    required this.bg2,
  });
}
