import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  bool _isLoading = true;

  // Profile fields
  final _nameController = TextEditingController(text: 'Mohammad Ashraf');
  final _phoneController = TextEditingController(text: '+91 9797 XXXXXX');
  final _districtController = TextEditingController();
  final _villageController = TextEditingController(text: 'Batpora, Shopian');
  final _landController = TextEditingController();

  String _farmerCategory = 'Marginal';
  List<String> _selectedCrops = ['Apple'];
  String _irrigationType = 'Canal';
  String _soilType = 'Sandy Loam';

  final List<String> _allCrops = ['Apple', 'Saffron', 'Paddy', 'Walnut', 'Cherry', 'Tomato', 'Maize'];
  final List<String> _categories = ['Marginal', 'Small', 'General'];
  final List<String> _irrigationTypes = ['Canal', 'Borewell', 'Rainwater', 'Drip', 'Mixed'];
  final List<String> _soilTypes = ['Sandy Loam', 'Clay', 'Loam', 'Silt', 'Black Soil'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final db = context.read<DatabaseService>();
    final profile = await db.getProfile();
    setState(() {
      _districtController.text = profile['district'] ?? 'Shopian';
      _landController.text = (profile['land_size'] ?? 1.0).toString();
      _farmerCategory = profile['farmer_category'] ?? 'Marginal';
      final cropsStr = profile['crops_grown'] ?? 'Apple';
      _selectedCrops = cropsStr.split(',').map((c) => c.trim()).toList();
      _isLoading = false;
    });
  }

  Future<void> _saveProfile() async {
    final db = context.read<DatabaseService>();
    await db.saveProfile({
      'land_size': double.tryParse(_landController.text) ?? 1.0,
      'farmer_category': _farmerCategory,
      'crops_grown': _selectedCrops.join(', '),
      'district': _districtController.text,
    });
    setState(() => _isEditing = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved successfully'),
          backgroundColor: Color(0xFF1E5631),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ── Profile hero header ────────────────────────────────────────
          _buildProfileHeader(),

          const SizedBox(height: 16),

          // ── Stats row ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _statCard('Land', '${_landController.text} Kanals', Icons.landscape),
                const SizedBox(width: 8),
                _statCard('Category', _farmerCategory, Icons.person),
                const SizedBox(width: 8),
                _statCard('District', _districtController.text, Icons.location_on),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Personal Info section ──────────────────────────────────────
          _sectionHeader('Personal Information', Icons.person_outline),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _buildField('Full Name', _nameController, Icons.badge_outlined, enabled: _isEditing),
                const SizedBox(height: 10),
                _buildField('Phone Number', _phoneController, Icons.phone_outlined, enabled: _isEditing, keyboardType: TextInputType.phone),
                const SizedBox(height: 10),
                _buildField('Village', _villageController, Icons.home_outlined, enabled: _isEditing),
                const SizedBox(height: 10),
                _buildField('District', _districtController, Icons.location_city_outlined, enabled: _isEditing),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Farm Information section ───────────────────────────────────
          _sectionHeader('Farm Details', Icons.agriculture_outlined),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _buildField('Land Size (Kanals)', _landController, Icons.straighten, enabled: _isEditing, keyboardType: TextInputType.number),
                const SizedBox(height: 10),

                // Farmer Category
                _buildDropdownField(
                  label: 'Farmer Category',
                  value: _farmerCategory,
                  items: _categories,
                  icon: Icons.category_outlined,
                  onChanged: _isEditing ? (v) => setState(() => _farmerCategory = v!) : null,
                ),
                const SizedBox(height: 10),

                // Irrigation type
                _buildDropdownField(
                  label: 'Irrigation Source',
                  value: _irrigationType,
                  items: _irrigationTypes,
                  icon: Icons.water_drop_outlined,
                  onChanged: _isEditing ? (v) => setState(() => _irrigationType = v!) : null,
                ),
                const SizedBox(height: 10),

                // Soil type
                _buildDropdownField(
                  label: 'Soil Type',
                  value: _soilType,
                  items: _soilTypes,
                  icon: Icons.terrain,
                  onChanged: _isEditing ? (v) => setState(() => _soilType = v!) : null,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Crops section ──────────────────────────────────────────────
          _sectionHeader('Crops Grown', Icons.local_florist_outlined),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allCrops.map((crop) {
                final isSelected = _selectedCrops.contains(crop);
                return FilterChip(
                  label: Text(crop),
                  selected: isSelected,
                  onSelected: _isEditing
                      ? (val) {
                          setState(() {
                            if (val) {
                              _selectedCrops.add(crop);
                            } else {
                              _selectedCrops.remove(crop);
                            }
                          });
                        }
                      : null,
                  selectedColor: const Color(0xFF1E5631),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          // ── Equipment section ──────────────────────────────────────────
          _sectionHeader('Equipment & Livestock', Icons.precision_manufacturing_outlined),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _equipmentRow('Hand Sprayer', Icons.sanitizer, true),
                _equipmentRow('Power Tiller', Icons.agriculture, true),
                _equipmentRow('Tractor', Icons.local_shipping, false),
                _equipmentRow('Drip Irrigation Kit', Icons.water, false),
                _equipmentRow('2 Cows', Icons.pets, true),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Save / Edit button ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _isEditing
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            _isEditing = false;
                            _loadProfile();
                          }),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E5631),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.save),
                          label: const Text('Save Profile'),
                          onPressed: _saveProfile,
                        ),
                      ),
                    ],
                  )
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E5631),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profile'),
                    onPressed: () => setState(() => _isEditing = true),
                  ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Helper widgets ────────────────────────────────────────────────────────

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E5631), Color(0xFF4CAF50)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white24,
            child: Text(
              _nameController.text.isNotEmpty
                  ? _nameController.text[0].toUpperCase()
                  : 'F',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nameController.text,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_villageController.text} • ${_districtController.text}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$_farmerCategory Farmer',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF1E5631), size: 20),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center),
            Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF1E5631)),
          const SizedBox(width: 6),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl, IconData icon,
      {bool enabled = true, TextInputType? keyboardType}) {
    return TextFormField(
      controller: ctrl,
      enabled: enabled,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        filled: !enabled,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        filled: onChanged == null,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _equipmentRow(String name, IconData icon, bool owned) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: owned ? const Color(0xFF1E5631) : Colors.grey.shade300, size: 20),
          const SizedBox(width: 10),
          Text(name, style: TextStyle(fontSize: 13, color: owned ? Colors.black87 : Colors.grey.shade400)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: owned ? Colors.green.shade50 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              owned ? 'Owned' : 'Not owned',
              style: TextStyle(
                fontSize: 10,
                color: owned ? Colors.green.shade700 : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _districtController.dispose();
    _villageController.dispose();
    _landController.dispose();
    super.dispose();
  }
}
