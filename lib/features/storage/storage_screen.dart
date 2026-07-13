import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../services/database_service.dart';

class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // Srinagar coordinates (Simulated User Location)
  final LatLng _userLocation = const LatLng(34.0837, 74.7973);
  
  Map<String, dynamic>? _selectedInventoryItem;
  int _storageWeeks = 4; // Default storage simulation time (4 weeks)

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  // Calculate distance between two coordinates using Euclidean approximation
  double _calculateDistanceKm(double lat1, double lng1, double lat2, double lng2) {
    const double latLength = 111.0; // 1 degree of latitude ~111km
    final double lngLength = 111.0 * cos(lat1 * pi / 180.0); // longitude adjusts by latitude cosine
    
    final double dLat = (lat1 - lat2) * latLength;
    final double dLng = (lng1 - lng2) * lngLength;
    
    return sqrt(dLat * dLat + dLng * dLng);
  }

  // Recommendation engine ranking function
  List<Map<String, dynamic>> _rankWarehouses({
    required List<Map<String, dynamic>> warehouses,
    required String targetCrop,
  }) {
    final ranked = warehouses.map((item) {
      final lat = (item['lat'] as num).toDouble();
      final lng = (item['lng'] as num).toDouble();
      
      final distance = _calculateDistanceKm(_userLocation.latitude, _userLocation.longitude, lat, lng);
      final specialtyCrops = item['crop_specialty'].toString().toLowerCase();
      
      // Calculate a suitability score
      double score = 100.0;
      
      // 1. Specialty penalty
      final isSpecialtyMatch = specialtyCrops.contains(targetCrop.toLowerCase());
      if (isSpecialtyMatch) {
        score += 50.0; // Bonus for specialization
      } else {
        score -= 50.0; // Penalty
      }
      
      // 2. Distance penalty (subtract score for distance)
      score -= (distance * 1.5);
      
      // 3. Price penalty
      final price = (item['price_per_unit_weekly'] as num).toDouble();
      score -= (price * 2.0);

      // 4. Capacity warning
      final capTotal = item['capacity_total'] as int;
      final capUsed = item['capacity_used'] as int;
      final capLeft = capTotal - capUsed;
      if (capLeft <= 0) {
        score -= 200.0; // Disqualify full warehouses
      }

      return {
        ...item,
        'distance_km': distance,
        'score': score,
        'is_specialty': isSpecialtyMatch,
        'capacity_left': capLeft,
      };
    }).toList();

    // Sort by suitability score descending
    ranked.sort((a, b) {
      final scoreA = a['score'] as double;
      final scoreB = b['score'] as double;
      return scoreB.compareTo(scoreA);
    });

    return ranked;
  }

  // Mandi Price trend lookup & Store-vs-Sell calculator
  Map<String, dynamic> _calculateStoreVsSell({
    required Map<String, dynamic> inventoryItem,
    required Map<String, dynamic> warehouse,
    required List<Map<String, dynamic>> mandiPrices,
    required int weeks,
  }) {
    final crop = inventoryItem['crop'] as String;
    final qty = (inventoryItem['quantity'] as num).toDouble();
    
    // Find representative mandi price
    final matchingMandis = mandiPrices.where((item) => item['crop'] == crop).toList();
    if (matchingMandis.isEmpty) {
      return {'verdict': 'No price data found for $crop.'};
    }
    
    // Use the highest current Mandi rate for the baseline
    matchingMandis.sort((a, b) => (b['price'] as num).compareTo(a['price'] as num));
    final baselineMandi = matchingMandis.first;
    final currentPrice = (baselineMandi['price'] as num).toDouble();
    
    // 1. Current immediate sell value
    final double sellNowValue = qty * currentPrice;

    // 2. Storage costs
    final double weeklyRate = (warehouse['price_per_unit_weekly'] as num).toDouble();
    final double storageCost = qty * weeklyRate * weeks;

    // 3. Simulated price trend appreciation
    // Apple appreciates ~₹40 per box/week. Saffron ~₹15/gram/week. Others ~₹3%.
    double appreciationPerWeek = 0;
    if (crop.toLowerCase() == 'apple') {
      appreciationPerWeek = 35.0; // Rs appreciation per box per week
    } else if (crop.toLowerCase() == 'saffron') {
      appreciationPerWeek = 15.0; // Rs appreciation per gram per week
    } else if (crop.toLowerCase() == 'paddy') {
      appreciationPerWeek = 40.0; // Rs appreciation per quintal per week
    } else {
      appreciationPerWeek = 12.0; // Rs appreciation per kg per week
    }

    final double expectedPriceAfterStorage = currentPrice + (appreciationPerWeek * weeks);
    final double expectedValueAfterStorage = qty * expectedPriceAfterStorage;
    
    // 4. Net benefit calculation
    final double netBenefit = expectedValueAfterStorage - sellNowValue - storageCost;
    final bool shouldStore = netBenefit > 0;

    String unitName = inventoryItem['unit'];

    final String verdictText = shouldStore
        ? "🍎 Storing $qty $unitName of $crop at ${warehouse['name']} for $weeks weeks costs an estimated ₹${storageCost.toStringAsFixed(0)}, but expected price increases to ₹${expectedPriceAfterStorage.toStringAsFixed(0)}/$unitName yield a net benefit of +₹${netBenefit.toStringAsFixed(0)} vs selling now."
        : "⚠️ Storing $qty $unitName of $crop is NOT recommended. Storage costs (₹${storageCost.toStringAsFixed(0)}) exceed the estimated future market appreciation. Selling now at ${baselineMandi['mandi']} nets ₹${sellNowValue.toStringAsFixed(0)} immediately.";

    return {
      'sell_now_value': sellNowValue,
      'storage_cost': storageCost,
      'expected_value': expectedValueAfterStorage,
      'net_benefit': netBenefit,
      'should_store': shouldStore,
      'verdict': verdictText,
      'current_rate': currentPrice,
      'future_rate': expectedPriceAfterStorage,
      'mandi_name': baselineMandi['mandi'],
    };
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DatabaseService>();

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          color: Theme.of(context).primaryColor.withOpacity(0.05),
          child: TabBar(
            controller: _tabController,
            indicatorColor: Theme.of(context).primaryColor,
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(icon: Icon(Icons.list_alt), text: "Recommendations"),
              Tab(icon: Icon(Icons.map_outlined), text: "Offline Map"),
            ],
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: db.getInventory(),
        builder: (context, invSnapshot) {
          if (!invSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final inventory = invSnapshot.data!.where((item) => item['status'] != 'Sold').toList();
          
          if (inventory.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.warehouse_outlined, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    const Text(
                      "No Active Harvest Stocks Found",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Go to the 'Ledger' tab and log a harvest inventory entry (e.g. 40 boxes of Apples) first. The agent will then recommend warehouses for your harvest.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }

          // Auto-select first item if current is empty or not in lists anymore
          if (_selectedInventoryItem == null || !inventory.any((item) => item['id'] == _selectedInventoryItem!['id'])) {
            _selectedInventoryItem = inventory.first;
          }

          // Fetch current selection updated record
          final currentSelection = inventory.firstWhere((item) => item['id'] == _selectedInventoryItem!['id']);
          final String targetCrop = currentSelection['crop'];

          final allWarehouses = db.getColdStorages();
          final rankedWarehouses = _rankWarehouses(warehouses: allWarehouses, targetCrop: targetCrop);
          final bestWarehouse = rankedWarehouses.first;
          
          final mandiPrices = db.getMandiPrices();
          
          // Calculator logic run
          final calculation = _calculateStoreVsSell(
            inventoryItem: currentSelection,
            warehouse: bestWarehouse,
            mandiPrices: mandiPrices,
            weeks: _storageWeeks,
          );

          return TabBarView(
            controller: _tabController,
            children: [
              // 1. RECOMMENDATION LIST TAB
              _buildRecommendationList(
                inventory: inventory,
                currentSelection: currentSelection,
                rankedWarehouses: rankedWarehouses,
                calculation: calculation,
              ),
              
              // 2. OFFLINE MAP VIEW TAB
              _buildOfflineMapView(rankedWarehouses),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRecommendationList({
    required List<Map<String, dynamic>> inventory,
    required Map<String, dynamic> currentSelection,
    required List<Map<String, dynamic>> rankedWarehouses,
    required Map<String, dynamic> calculation,
  }) {
    final bool isStorageViable = calculation['should_store'] ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Crop Selector Dropdown Header
          Card(
            color: Colors.grey.shade50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.inventory, color: Color(0xFF1E5631)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: currentSelection['id'],
                        isExpanded: true,
                        items: inventory.map((item) {
                          return DropdownMenuItem<int>(
                            value: item['id'],
                            child: Text(
                              "${item['crop']} Harvest (${item['quantity']} ${item['unit']} - ${item['status']})",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedInventoryItem = inventory.firstWhere((item) => item['id'] == val);
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 12),

          // Store-vs-Sell Yield Recommendation Card (The "Agent Verdict")
          Card(
            color: isStorageViable ? Colors.green.shade50 : Colors.orange.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: isStorageViable ? Colors.green.shade300 : Colors.orange.shade300, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isStorageViable ? Icons.insights : Icons.warning_amber_rounded,
                        color: isStorageViable ? Colors.green.shade700 : Colors.orange.shade800,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isStorageViable ? "Recommendation: Store Crop Stock" : "Recommendation: Sell Now",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isStorageViable ? Colors.green.shade800 : Colors.orange.shade900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    calculation['verdict'] ?? '',
                    style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.black87),
                  ),
                  const Divider(height: 16),
                  
                  // Interactive Duration Selector Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Storage Period: $_storageWeeks Weeks",
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(
                        width: 150,
                        height: 30,
                        child: Slider(
                          value: _storageWeeks.toDouble(),
                          min: 1,
                          max: 12,
                          divisions: 11,
                          activeColor: const Color(0xFF1E5631),
                          onChanged: (val) {
                            setState(() {
                              _storageWeeks = val.round();
                            });
                          },
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Price Comparison Table Title
          const Text(
            "Recommended Warehouses (Ranked by Suitability):",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),

          // Ranks List comparison cards
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rankedWarehouses.length,
            itemBuilder: (context, index) {
              final w = rankedWarehouses[index];
              final distance = w['distance_km'] as double;
              final fee = (w['price_per_unit_weekly'] as num).toDouble();
              final isBest = index == 0;
              final isSpecialty = w['is_specialty'] as bool;
              final capLeft = w['capacity_left'] as int;

              final totalEstFee = currentSelection['quantity'] * fee * _storageWeeks;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isBest ? const Color(0xFFD4AF37) : Colors.grey.shade300,
                    width: isBest ? 2.0 : 1.0,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Text(
                                  w['name'],
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                if (isBest) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFD4AF37),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text("Best Fit", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.black)),
                                  )
                                ]
                              ],
                            ),
                          ),
                          Text(
                            "₹$fee/${w['unit_name']}/wk",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1E5631)),
                          )
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text("Location: ${w['location']} • Specialty: ${w['crop_specialty']}", style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Logistics: ${distance.toStringAsFixed(1)} km away", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          Text(
                            "Est. Cost ($_storageWeeks wks): ₹${totalEstFee.toStringAsFixed(0)}",
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Capacity left: $capLeft units",
                            style: TextStyle(fontSize: 10, color: capLeft > 10000 ? Colors.green : Colors.red),
                          ),
                          if (!isSpecialty)
                            Text(
                              "⚠️ Lacks crop specialization",
                              style: TextStyle(fontSize: 9, color: Colors.orange.shade800, fontWeight: FontWeight.w500),
                            ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineMapView(List<Map<String, dynamic>> warehouses) {
    // Generate map markers
    final List<Marker> markers = [
      // 1. Farmer Marker
      Marker(
        point: _userLocation,
        width: 40,
        height: 40,
        child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.home_work, color: Color(0xFF1E5631), size: 28),
        ),
      ),
      // 2. Warehouse Markers
      ...warehouses.map((w) {
        final double lat = (w['lat'] as num).toDouble();
        final double lng = (w['lng'] as num).toDouble();
        final isSpecial = w['is_specialty'] as bool;

        return Marker(
          point: LatLng(lat, lng),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () {
              _showWarehouseInfoDialog(w);
            },
            child: Container(
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(
                Icons.warehouse, 
                color: isSpecial ? Colors.blue.shade700 : Colors.grey.shade600, 
                size: 26,
              ),
            ),
          ),
        );
      })
    ];

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _userLocation,
              initialZoom: 10.0,
            ),
            children: [
              TileLayer(
                urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                userAgentPackageName: 'com.emlyai.rahbar',
              ),
              MarkerLayer(markers: markers),
            ],
          ),
          
          // Map floating UI help card
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: Card(
              color: Colors.white.withOpacity(0.92),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Showing facilities as pins. Tapping a pin reveals monthly costs and specialties. Green icon is your farm.",
                        style: TextStyle(fontSize: 11, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  void _showWarehouseInfoDialog(Map<String, dynamic> w) {
    showDialog(
      context: context,
      builder: (ctx) {
        final fee = w['price_per_unit_weekly'] as double;
        final capTotal = w['capacity_total'] as int;
        final capUsed = w['capacity_used'] as int;

        return AlertDialog(
          title: Text(w['name']),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Location: ${w['location']}"),
              const SizedBox(height: 6),
              Text("Crop Specialty: ${w['crop_specialty']}"),
              const SizedBox(height: 6),
              Text("Storage Fee: ₹$fee/${w['unit_name']}/week"),
              const SizedBox(height: 6),
              Text("Capacity: $capUsed / $capTotal units used"),
              const SizedBox(height: 12),
              const Text(
                "NOTE: Map runs offline using OSM cache layer. Fresh tiles fetch when signal restores.",
                style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: const Text("Close"),
              onPressed: () => Navigator.pop(ctx),
            )
          ],
        );
      },
    );
  }
}
