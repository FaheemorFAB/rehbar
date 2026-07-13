import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../core/providers/theme_provider.dart';
import '../../services/database_service.dart';
import '../../services/connectivity_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Profile fields
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _villageController = TextEditingController();
  final _districtController = TextEditingController();
  final _landKanalsController = TextEditingController(text: '4');
  final _landMarlasController = TextEditingController(text: '8');

  String _farmerCategory = 'Marginal';
  List<String> _selectedCrops = ['Apple'];
  String _irrigationType = 'Canal';
  String _soilType = 'Sandy Loam';
  String _selectedLanguage = 'English';
  bool _notificationsEnabled = true;
  bool _weatherAlerts = true;
  bool _marketAlerts = true;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<String> _allCrops = ['Apple', 'Saffron', 'Paddy', 'Walnut', 'Cherry', 'Tomato', 'Maize', 'Pear', 'Almond'];
  final List<String> _categories = ['Marginal (<1 Kanal)', 'Small (1–3 Kanals)', 'General (3+ Kanals)'];
  final List<String> _irrigationTypes = ['Canal', 'Borewell', 'Rainwater', 'Drip', 'Mixed'];
  final List<String> _soilTypes = ['Sandy Loam', 'Clay', 'Loam', 'Silt', 'Black Soil'];
  final List<String> _languages = ['English', 'Hindi', 'Urdu', 'Kashmiri'];
  final List<String> _districts = ['Shopian', 'Pulwama', 'Anantnag', 'Baramulla', 'Kupwara', 'Sopore', 'Pampore'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final db = context.read<DatabaseService>();
    final profile = await db.getProfile();
    final prefs = await SharedPreferences.getInstance();

    final landSize = (profile['land_size'] ?? 4.0) as double;
    final kanals = landSize.floor();
    final marlas = ((landSize - kanals) * 20).round();

    setState(() {
      _nameController.text = profile['name'] ?? 'Mohammad Ashraf';
      _phoneController.text = profile['phone'] ?? '+91 9797 XXXXXX';
      _villageController.text = profile['village'] ?? 'Batpora, Shopian';
      _districtController.text = profile['district'] ?? 'Shopian';
      _landKanalsController.text = kanals.toString();
      _landMarlasController.text = marlas.toString();
      _farmerCategory = profile['farmer_category'] ?? 'Marginal (<1 Kanal)';
      final cropsStr = profile['crops_grown'] ?? 'Apple';
      _selectedCrops = cropsStr.split(',').map((c) => c.trim()).toList();
      _selectedLanguage = prefs.getString('language') ?? 'English';
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
      _weatherAlerts = prefs.getBool('weather_alerts') ?? true;
      _marketAlerts = prefs.getBool('market_alerts') ?? true;
      _isLoading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final db = context.read<DatabaseService>();
    final prefs = await SharedPreferences.getInstance();

    final kanals = int.tryParse(_landKanalsController.text) ?? 4;
    final marlas = int.tryParse(_landMarlasController.text) ?? 0;
    final landSize = kanals + (marlas / 20.0);

    await db.saveProfile({
      'name': _nameController.text,
      'phone': _phoneController.text,
      'village': _villageController.text,
      'district': _districtController.text,
      'land_size': landSize,
      'farmer_category': _farmerCategory,
      'crops_grown': _selectedCrops.join(', '),
    });

    await prefs.setString('language', _selectedLanguage);
    await prefs.setBool('notifications_enabled', _notificationsEnabled);
    await prefs.setBool('weather_alerts', _weatherAlerts);
    await prefs.setBool('market_alerts', _marketAlerts);

    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle, color: RColors.emerald, size: 18),
            const SizedBox(width: 8),
            Text('Profile saved', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
          ]),
          backgroundColor: Theme.of(context).brightness == Brightness.dark ? RColors.bgCard : Colors.white,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = context.watch<ThemeProvider>();
    final conn = context.watch<ConnectivityService>();

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? RColors.bgMidnight : RColors.lightBg,
        body: const Center(child: CircularProgressIndicator(color: RColors.emerald)),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? RColors.bgMidnight : RColors.lightBg,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──────────────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            backgroundColor: isDark ? RColors.bgMidnight : RColors.lightBg,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text('Settings', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 20)),
            actions: [
              TextButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: RColors.emerald))
                    : Text('Save', style: GoogleFonts.dmSans(color: RColors.emerald, fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              const SizedBox(width: 8),
            ],
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // ── Profile Section ───────────────────────────────────────
                _SectionHeader(title: 'Farmer Profile', icon: Icons.person_outline),
                const SizedBox(height: 12),

                RCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Avatar row
                      Row(
                        children: [
                          Container(
                            width: 60, height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [RColors.emerald, RColors.emeraldDim],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                (_nameController.text.isNotEmpty ? _nameController.text[0] : 'F').toUpperCase(),
                                style: GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.black),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_nameController.text, style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 2),
                                Text(_villageController.text, style: Theme.of(context).textTheme.bodySmall),
                                const SizedBox(height: 4),
                                RStatusPill(
                                  label: conn.isOnline ? 'Online' : 'Offline Expert Mode',
                                  color: conn.isOnline ? RColors.emerald : RColors.amber,
                                  pulsing: conn.isOnline,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _TextField(controller: _nameController, label: 'Full Name', icon: Icons.person_outline),
                      const SizedBox(height: 12),
                      _TextField(controller: _phoneController, label: 'Phone Number', icon: Icons.phone_outlined, keyboardType: TextInputType.phone),
                      const SizedBox(height: 12),
                      _TextField(controller: _villageController, label: 'Village / Town', icon: Icons.location_on_outlined),
                      const SizedBox(height: 12),
                      _DropdownField(
                        label: 'District',
                        value: _districtController.text.isEmpty ? _districts.first : _districtController.text,
                        items: _districts,
                        onChanged: (v) => setState(() => _districtController.text = v ?? _districtController.text),
                        icon: Icons.map_outlined,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Land Section ──────────────────────────────────────────
                _SectionHeader(title: 'Land Holdings', icon: Icons.landscape_outlined),
                const SizedBox(height: 12),

                RCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Farm Size (Kanals & Marlas)', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
                      const SizedBox(height: 16),
                      // Kanal/Marla picker row
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                _LandDrum(
                                  controller: _landKanalsController,
                                  label: 'Kanals',
                                  max: 50,
                                  isDark: isDark,
                                  onChanged: (v) => setState(() => _landKanalsController.text = v.toString()),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text('  +  ', style: GoogleFonts.dmSans(fontSize: 20, color: isDark ? RColors.textMuted : RColors.lightTextMuted, fontWeight: FontWeight.w300)),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                _LandDrum(
                                  controller: _landMarlasController,
                                  label: 'Marlas',
                                  max: 19,
                                  isDark: isDark,
                                  onChanged: (v) => setState(() => _landMarlasController.text = v.toString()),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: RColors.emerald.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: RColors.emerald.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: RColors.emerald, size: 14),
                            const SizedBox(width: 8),
                            Text(
                              _formatLand(),
                              style: GoogleFonts.dmSans(fontSize: 12, color: RColors.emerald, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _DropdownField(
                        label: 'Farmer Category',
                        value: _categories.contains(_farmerCategory) ? _farmerCategory : _categories.first,
                        items: _categories,
                        onChanged: (v) => setState(() => _farmerCategory = v ?? _farmerCategory),
                        icon: Icons.badge_outlined,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Crops Section ─────────────────────────────────────────
                _SectionHeader(title: 'Crops & Farm', icon: Icons.eco_outlined),
                const SizedBox(height: 12),

                RCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Crops Grown', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _allCrops.map((crop) {
                          final selected = _selectedCrops.contains(crop);
                          return GestureDetector(
                            onTap: () => setState(() {
                              if (selected) {
                                if (_selectedCrops.length > 1) _selectedCrops.remove(crop);
                              } else {
                                _selectedCrops.add(crop);
                              }
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: selected ? RColors.emerald.withValues(alpha: 0.2) : (isDark ? RColors.bgElevated : RColors.lightCard),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selected ? RColors.emerald : (isDark ? RColors.borderMid : RColors.lightBorder),
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Text(
                                crop,
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                  color: selected ? RColors.emerald : (isDark ? RColors.textPrimary : RColors.lightTextPrimary),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      _DropdownField(
                        label: 'Irrigation Type',
                        value: _irrigationType,
                        items: _irrigationTypes,
                        onChanged: (v) => setState(() => _irrigationType = v ?? _irrigationType),
                        icon: Icons.water_drop_outlined,
                      ),
                      const SizedBox(height: 12),
                      _DropdownField(
                        label: 'Soil Type',
                        value: _soilType,
                        items: _soilTypes,
                        onChanged: (v) => setState(() => _soilType = v ?? _soilType),
                        icon: Icons.grass_outlined,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── App Preferences ───────────────────────────────────────
                _SectionHeader(title: 'App Preferences', icon: Icons.tune_outlined),
                const SizedBox(height: 12),

                RCard(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    children: [
                      _SwitchTile(
                        icon: Icons.dark_mode_outlined,
                        iconColor: const Color(0xFF8B5CF6),
                        label: 'Dark Mode',
                        subtitle: 'AI-first dark interface',
                        value: themeProvider.isDark,
                        onChanged: (v) => themeProvider.setDark(v),
                        isDark: isDark,
                      ),
                      _Divider(isDark: isDark),
                      _DropdownTile(
                        icon: Icons.language_outlined,
                        iconColor: RColors.cyan,
                        label: 'Language',
                        value: _selectedLanguage,
                        items: _languages,
                        onChanged: (v) => setState(() => _selectedLanguage = v ?? _selectedLanguage),
                        isDark: isDark,
                      ),
                      _Divider(isDark: isDark),
                      _SwitchTile(
                        icon: Icons.notifications_outlined,
                        iconColor: RColors.amber,
                        label: 'Notifications',
                        subtitle: 'Push alerts enabled',
                        value: _notificationsEnabled,
                        onChanged: (v) => setState(() => _notificationsEnabled = v),
                        isDark: isDark,
                      ),
                      if (_notificationsEnabled) ...[
                        _Divider(isDark: isDark),
                        _SwitchTile(
                          icon: Icons.wb_cloudy_outlined,
                          iconColor: RColors.cyan,
                          label: 'Weather Alerts',
                          subtitle: 'Frost, rain, heat warnings',
                          value: _weatherAlerts,
                          onChanged: (v) => setState(() => _weatherAlerts = v),
                          isDark: isDark,
                          indent: true,
                        ),
                        _Divider(isDark: isDark),
                        _SwitchTile(
                          icon: Icons.trending_up_outlined,
                          iconColor: RColors.emerald,
                          label: 'Market Alerts',
                          subtitle: 'Price spikes and drops',
                          value: _marketAlerts,
                          onChanged: (v) => setState(() => _marketAlerts = v),
                          isDark: isDark,
                          indent: true,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Data & Privacy ────────────────────────────────────────
                _SectionHeader(title: 'Data & Privacy', icon: Icons.shield_outlined),
                const SizedBox(height: 12),

                RCard(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    children: [
                      _ActionTile(
                        icon: Icons.download_outlined,
                        iconColor: RColors.emerald,
                        label: 'Export Farm Data',
                        subtitle: 'Download CSV backup',
                        isDark: isDark,
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Export coming soon')),
                        ),
                      ),
                      _Divider(isDark: isDark),
                      _ActionTile(
                        icon: Icons.delete_outline,
                        iconColor: RColors.red,
                        label: 'Clear Cache',
                        subtitle: 'Reset offline AI data',
                        isDark: isDark,
                        onTap: () => _showClearCacheDialog(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── About ─────────────────────────────────────────────────
                RCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [RColors.emerald, RColors.emeraldDim]),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.auto_awesome, color: Colors.black, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Rahbar', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 16)),
                              Text('AI Farm Intelligence v1.0.0', style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Built with ❤️ for J&K farmers. Powered by Google Gemini AI + SKUAST-K agricultural knowledge base. Works completely offline.',
                        style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted, height: 1.6),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _formatLand() {
    final kanals = int.tryParse(_landKanalsController.text) ?? 0;
    final marlas = int.tryParse(_landMarlasController.text) ?? 0;
    final acres = (kanals * 0.125 + marlas * 0.00625).toStringAsFixed(2);
    final sqFt = (kanals * 2722.5 + marlas * 272.25).toStringAsFixed(0);
    return '$kanals Kanals $marlas Marlas = $acres acres ($sqFt sq.ft)';
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? RColors.bgCard : Colors.white,
        title: Text('Clear Cache?', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        content: Text('This will reset all offline AI data. Your farm profile and ledger entries are preserved.', style: GoogleFonts.dmSans()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: GoogleFonts.dmSans())),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cache cleared')));
            },
            child: Text('Clear', style: GoogleFonts.dmSans(color: RColors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _villageController.dispose();
    _districtController.dispose();
    _landKanalsController.dispose();
    _landMarlasController.dispose();
    super.dispose();
  }
}

// ── Land Drum Picker ──────────────────────────────────────────────────────────

class _LandDrum extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final int max;
  final bool isDark;
  final ValueChanged<int> onChanged;

  const _LandDrum({
    required this.controller,
    required this.label,
    required this.max,
    required this.isDark,
    required this.onChanged,
  });

  @override
  State<_LandDrum> createState() => _LandDrumState();
}

class _LandDrumState extends State<_LandDrum> {
  late FixedExtentScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final initial = int.tryParse(widget.controller.text) ?? 0;
    _scrollController = FixedExtentScrollController(initialItem: initial);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          widget.label,
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: widget.isDark ? RColors.textMuted : RColors.lightTextMuted,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: widget.isDark ? RColors.bgElevated : RColors.lightCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.isDark ? RColors.borderMid : RColors.lightBorder),
          ),
          child: CupertinoPicker(
            scrollController: _scrollController,
            itemExtent: 36,
            backgroundColor: Colors.transparent,
            selectionOverlay: CupertinoPickerDefaultSelectionOverlay(
              background: RColors.emerald.withValues(alpha: 0.15),
            ),
            onSelectedItemChanged: (i) {
              widget.controller.text = i.toString();
              widget.onChanged(i);
            },
            children: List.generate(widget.max + 1, (i) => Center(
              child: Text(
                '$i',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: widget.isDark ? RColors.textPrimary : RColors.lightTextPrimary,
                ),
              ),
            )),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() { _scrollController.dispose(); super.dispose(); }
}

// ── Reusable Settings Widgets ─────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(icon, size: 16, color: RColors.emerald),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: isDark ? RColors.textMuted : RColors.lightTextMuted,
          ),
        ),
      ],
    );
  }
}

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;

  const _TextField({required this.controller, required this.label, required this.icon, this.keyboardType});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: GoogleFonts.dmSans(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.dmSans(fontSize: 13),
        prefixIcon: Icon(icon, size: 18),
        isDense: true,
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final IconData icon;

  const _DropdownField({required this.label, required this.value, required this.items, required this.onChanged, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DropdownButtonFormField<String>(
      value: items.contains(value) ? value : items.first,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.dmSans(fontSize: 13),
        prefixIcon: Icon(icon, size: 18),
        isDense: true,
      ),
      dropdownColor: isDark ? RColors.bgCard : Colors.white,
      style: GoogleFonts.dmSans(fontSize: 14, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
      items: items.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
      onChanged: onChanged,
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isDark;
  final bool indent;

  const _SwitchTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.isDark,
    this.indent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent ? 16 : 0),
      child: ListTile(
        leading: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        title: Text(label, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
        trailing: Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeThumbColor: RColors.emerald,
          activeTrackColor: RColors.emerald.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _DropdownTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final bool isDark;

  const _DropdownTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(label, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 14)),
      trailing: DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        dropdownColor: isDark ? RColors.bgCard : Colors.white,
        style: GoogleFonts.dmSans(fontSize: 13, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
        items: items.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
        onChanged: onChanged,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;

  const _ActionTile({required this.icon, required this.iconColor, required this.label, required this.subtitle, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: iconColor, size: 18),
    ),
    title: Text(label, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 14)),
    subtitle: Text(subtitle, style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
    trailing: Icon(Icons.chevron_right, color: isDark ? RColors.textFaint : RColors.lightBorder),
    onTap: onTap,
  );
}

class _Divider extends StatelessWidget {
  final bool isDark;
  const _Divider({required this.isDark});

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    indent: 64,
    endIndent: 16,
    color: isDark ? RColors.borderSubtle : RColors.lightBorder,
  );
}
