import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/database_service.dart';
import '../../services/connectivity_service.dart';

class SchemesScreen extends StatefulWidget {
  const SchemesScreen({super.key});

  @override
  State<SchemesScreen> createState() => _SchemesScreenState();
}

class _SchemesScreenState extends State<SchemesScreen> {
  bool _profileExpanded = false;
  
  // Profile editing local controllers
  final _landController = TextEditingController();
  String _selectedCategory = 'Marginal';
  String _selectedDistrict = 'Shopian';
  final Map<String, bool> _cropsGrownSelected = {
    'Apple': true,
    'Saffron': false,
    'Paddy': false,
    'Walnut': false,
  };

  final List<String> _districts = ['Shopian', 'Sopore', 'Pulwama', 'Srinagar', 'Anantnag', 'Kupwara', 'Budgam'];

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final db = context.read<DatabaseService>();
    final profile = await db.getProfile();
    setState(() {
      _landController.text = profile['land_size'].toString();
      _selectedCategory = profile['farmer_category'];
      _selectedDistrict = profile['district'];
      
      final crops = (profile['crops_grown'] as String).split(',');
      for (var c in _cropsGrownSelected.keys) {
        _cropsGrownSelected[c] = crops.contains(c);
      }
    });
  }

  Future<void> _saveProfile(DatabaseService db) async {
    final double land = double.tryParse(_landController.text) ?? 1.0;
    final String category = _selectedCategory;
    final String district = _selectedDistrict;
    
    final selectedCrops = _cropsGrownSelected.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    
    if (selectedCrops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one crop grown")),
      );
      return;
    }

    final cropsGrown = selectedCrops.join(',');

    await db.saveProfile({
      'land_size': land,
      'farmer_category': category,
      'crops_grown': cropsGrown,
      'district': district,
    });

    setState(() {
      _profileExpanded = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Farmer profile updated. Schemes auto-filtered.")),
      );
    }
  }

  // Local eligibility checking algorithm
  Map<String, dynamic> _evaluateEligibility({
    required Map<String, dynamic> scheme,
    required double landSize,
    required String category,
    required List<String> farmerCrops,
  }) {
    List<String> passedCriteria = [];
    List<String> failedCriteria = [];
    bool isEligible = true;

    // 1. Land size check
    final minLand = (scheme['min_land'] as num).toDouble();
    final maxLand = (scheme['max_land'] as num).toDouble();
    if (landSize >= minLand && landSize <= maxLand) {
      passedCriteria.add("Land Size: ${landSize}ha falls within ${minLand}ha - ${maxLand}ha");
    } else {
      isEligible = false;
      failedCriteria.add("Land Size: ${landSize}ha is outside required limit of ${minLand}ha - ${maxLand}ha");
    }

    // 2. Category check
    final String allowedCats = scheme['categories'] as String;
    if (allowedCats.contains(category)) {
      passedCriteria.add("Farmer Class: '$category' is eligible");
    } else {
      isEligible = false;
      failedCriteria.add("Farmer Class: '$category' is not included in: $allowedCats");
    }

    // 3. Crop check
    final String allowedCrops = scheme['crops'] as String;
    final matchesCrop = farmerCrops.any((crop) => allowedCrops.contains(crop));
    if (matchesCrop) {
      passedCriteria.add("Crops: Grown crop matches scheme specialization");
    } else {
      isEligible = false;
      failedCriteria.add("Crops: Growing crops does not match specialized scheme crops ($allowedCrops)");
    }

    // Score calculation
    double score = 0.0;
    if (landSize >= minLand && landSize <= maxLand) score += 33.3;
    if (allowedCats.contains(category)) score += 33.3;
    if (matchesCrop) score += 33.4;

    return {
      'is_eligible': isEligible,
      'score': score.round(),
      'passed': passedCriteria,
      'failed': failedCriteria,
    };
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DatabaseService>();

    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>>(
        future: db.getProfile(),
        builder: (context, profileSnapshot) {
          if (!profileSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final profile = profileSnapshot.data!;
          final landSize = profile['land_size'] as double;
          final category = profile['farmer_category'] as String;
          final district = profile['district'] as String;
          final cropsGrown = profile['crops_grown'] as String;
          final farmerCrops = cropsGrown.split(',');

          final allSchemes = db.getSchemesList();

          return Column(
            children: [
              // Collapsible Farmer Profile Header Card
              Card(
                margin: const EdgeInsets.all(10),
                color: Theme.of(context).primaryColor.withOpacity(0.06),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Farmer Profile (Region: $district)",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Land: ${landSize}ha • Class: $category • Crops: $cropsGrown",
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                          TextButton.icon(
                            icon: Icon(_profileExpanded ? Icons.expand_less : Icons.edit, size: 16),
                            label: Text(_profileExpanded ? "Collapse" : "Edit Profile", style: const TextStyle(fontSize: 12)),
                            onPressed: () {
                              setState(() {
                                _profileExpanded = !_profileExpanded;
                              });
                            },
                          ),
                        ],
                      ),
                      
                      // Expanded Profile Fields
                      if (_profileExpanded) ...[
                        const Divider(height: 16),
                        TextField(
                          controller: _landController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: "Land Holding Size (in Hectares)",
                            hintText: "e.g. 1.2",
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedCategory,
                                decoration: const InputDecoration(labelText: "Farmer Category"),
                                items: const [
                                  DropdownMenuItem(value: 'Marginal', child: Text("Marginal (< 1ha)")),
                                  DropdownMenuItem(value: 'Small', child: Text("Small (1 - 2ha)")),
                                  DropdownMenuItem(value: 'General', child: Text("General (> 2ha)")),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedCategory = val ?? 'Marginal';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedDistrict,
                                decoration: const InputDecoration(labelText: "District"),
                                items: _districts.map((d) {
                                  return DropdownMenuItem(value: d, child: Text(d));
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    _selectedDistrict = val ?? 'Shopian';
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text("Crops Grown (select all that apply):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: _cropsGrownSelected.keys.map((cropKey) {
                            return FilterChip(
                              label: Text(cropKey),
                              selected: _cropsGrownSelected[cropKey]!,
                              onSelected: (bool selected) {
                                setState(() {
                                  _cropsGrownSelected[cropKey] = selected;
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              child: const Text("Cancel"),
                              onPressed: () {
                                _loadProfileData();
                                setState(() {
                                  _profileExpanded = false;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1E5631),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _saveProfile(db),
                              child: const Text("Apply Details"),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 2. Filtered Schemes List
              Expanded(
                child: FutureBuilder<List<String>>(
                  future: db.getAppliedSchemes(),
                  builder: (context, appliedSnapshot) {
                    if (!appliedSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final appliedList = appliedSnapshot.data!;

                    // Compute evaluations
                    final evaluatedSchemes = allSchemes.map((scheme) {
                      final eval = _evaluateEligibility(
                        scheme: scheme,
                        landSize: landSize,
                        category: category,
                        farmerCrops: farmerCrops,
                      );
                      return {
                        'scheme': scheme,
                        'eval': eval,
                        'is_applied': appliedList.contains(scheme['id']),
                      };
                    }).toList();

                    // Sort by eligibility score
                    evaluatedSchemes.sort((a, b) {
                      final scoreA = (a['eval'] as Map)['score'] as int;
                      final scoreB = (b['eval'] as Map)['score'] as int;
                      return scoreB.compareTo(scoreA);
                    });

                    return ListView.builder(
                      itemCount: evaluatedSchemes.length,
                      itemBuilder: (context, index) {
                        final item = evaluatedSchemes[index];
                        final scheme = item['scheme'] as Map<String, dynamic>;
                        final eval = item['eval'] as Map<String, dynamic>;
                        final isApplied = item['is_applied'] as bool;
                        final isEligible = eval['is_eligible'] as bool;

                        return _buildSchemeCard(db, scheme, eval, isEligible, isApplied);
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSchemeCard(
    DatabaseService db,
    Map<String, dynamic> scheme,
    Map<String, dynamic> eval,
    bool isEligible,
    bool isApplied,
  ) {
    final schemeId = scheme['id'] as String;
    final int score = eval['score'] as int;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: ExpansionTile(
        title: Row(
          children: [
            Expanded(
              child: Text(
                scheme['name'],
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isEligible ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isEligible ? Colors.green : Colors.orange),
              ),
              child: Text(
                isEligible ? "Match: $score%" : "Match: $score%",
                style: TextStyle(
                  fontSize: 10, 
                  color: isEligible ? Colors.green.shade800 : Colors.orange.shade900,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              scheme['description'],
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (isApplied)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.blue),
                    ),
                    child: Text(
                      "Applied",
                      style: TextStyle(fontSize: 9, color: Colors.blue.shade900, fontWeight: FontWeight.bold),
                    ),
                  ),
                const Icon(Icons.info_outline, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  "Land limit: ${scheme['min_land']}-${scheme['max_land']}ha",
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                // Why Eligible Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Eligibility Criteria Analysis:",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => _showWhyEligibleDialog(scheme['name'], eval),
                      child: const Text("Explain Why", style: TextStyle(fontSize: 10)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildCriteriaBulletList(eval),
                
                const SizedBox(height: 12),
                const Text(
                  "Required Documents Checklist (Offline Progress):",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                const SizedBox(height: 6),
                
                // Documents checklist builder
                FutureBuilder<List<String>>(
                  future: db.getCheckedDocuments(schemeId),
                  builder: (context, docSnapshot) {
                    if (!docSnapshot.hasData) return const SizedBox.shrink();
                    final tickedDocs = docSnapshot.data!;
                    final List<String> requiredDocs = List<String>.from(scheme['documents']);

                    return Column(
                      children: requiredDocs.map((docName) {
                        final isChecked = tickedDocs.contains(docName);
                        return CheckboxListTile(
                          title: Text(docName, style: const TextStyle(fontSize: 12)),
                          value: isChecked,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            db.toggleDocumentCheck(schemeId, docName, val ?? false);
                          },
                        );
                      }).toList(),
                    );
                  },
                ),

                const SizedBox(height: 12),
                const Text("Official contact info:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                Text(scheme['official_contact'], style: const TextStyle(fontSize: 11, color: Colors.black54)),
                
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: Icon(isApplied ? Icons.check_circle : Icons.add_circle_outline),
                        label: Text(isApplied ? "Applied (Undo)" : "Mark as Applied"),
                        onPressed: () {
                          db.toggleSchemeApplied(schemeId, !isApplied);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E5631),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.language, size: 16),
                        label: const Text("Open Portal", style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          // Simple mock click warning for offline
                          final conn = context.read<ConnectivityService>();
                          if (!conn.isOnline) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Cannot open portal. Internet connection is required."),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          } else {
                            // Offline verification checks passed
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Opening portal: ${scheme['portal_url']}"),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCriteriaBulletList(Map<String, dynamic> eval) {
    final List<String> passed = List<String>.from(eval['passed']);
    final List<String> failed = List<String>.from(eval['failed']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...passed.map((p) => Row(
              children: [
                const Icon(Icons.check, color: Colors.green, size: 14),
                const SizedBox(width: 6),
                Expanded(child: Text(p, style: const TextStyle(fontSize: 11, color: Colors.green))),
              ],
            )),
        ...failed.map((f) => Row(
              children: [
                const Icon(Icons.close, color: Colors.red, size: 14),
                const SizedBox(width: 6),
                Expanded(child: Text(f, style: const TextStyle(fontSize: 11, color: Colors.red))),
              ],
            )),
      ],
    );
  }

  void _showWhyEligibleDialog(String schemeName, Map<String, dynamic> eval) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(schemeName),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Analysis of eligibility rules:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _buildCriteriaBulletList(eval),
            ],
          ),
          actions: [
            TextButton(
              child: const Text("Got it"),
              onPressed: () => Navigator.pop(ctx),
            )
          ],
        );
      },
    );
  }
}
