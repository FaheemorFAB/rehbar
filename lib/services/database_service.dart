import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class DatabaseService extends ChangeNotifier {
  Database? _db;
  bool _isInitialized = false;

  // Web in-memory fallback tables
  final List<Map<String, dynamic>> _webTransactions = [];
  final List<Map<String, dynamic>> _webInventory = [];
  final Map<String, dynamic> _webProfile = {
    'land_size': 0.0,
    'farmer_category': 'Marginal', // Marginal, Small, General
    'crops_grown': 'Apple', // Comma separated e.g. "Apple,Saffron"
    'district': 'Shopian',
  };
  final Set<String> _webCompletedDocuments = {}; // format: "schemeId_docName"
  final Set<String> _webAppliedSchemes = {}; // format: "schemeId"

  // Constants
  static const String dbName = 'rahbar_farm.db';

  DatabaseService() {
    initDatabase();
  }

  bool get isInitialized => _isInitialized;

  Future<void> initDatabase() async {
    if (kIsWeb) {
      _isInitialized = true;
      notifyListeners();
      return;
    }

    try {
      final dbPath = await getDatabasesPath();
      final path = p.join(dbPath, dbName);

      _db = await openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          // 1. Transactions Table
          await db.execute('''
            CREATE TABLE transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL,
              type TEXT NOT NULL, -- Sale, Expense
              crop TEXT NOT NULL,
              amount REAL NOT NULL,
              vendor TEXT,
              note TEXT
            )
          ''');

          // 2. Inventory Table
          await db.execute('''
            CREATE TABLE inventory (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL,
              crop TEXT NOT NULL,
              quantity REAL NOT NULL,
              unit TEXT NOT NULL, -- Box, Quintal, Kg
              status TEXT NOT NULL -- Unsold, Stored, Sold
            )
          ''');

          // 3. Profile Table
          await db.execute('''
            CREATE TABLE profile (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              land_size REAL NOT NULL,
              farmer_category TEXT NOT NULL,
              crops_grown TEXT NOT NULL,
              district TEXT NOT NULL
            )
          ''');

          // Insert default profile
          await db.insert('profile', {
            'land_size': 1.0,
            'farmer_category': 'Marginal',
            'crops_grown': 'Apple',
            'district': 'Shopian'
          });

          // 4. Scheme Document Ticks Table
          await db.execute('''
            CREATE TABLE document_ticks (
              scheme_id TEXT NOT NULL,
              doc_name TEXT NOT NULL,
              is_checked INTEGER NOT NULL DEFAULT 0,
              PRIMARY KEY (scheme_id, doc_name)
            )
          ''');

          // 5. Applied Schemes Table
          await db.execute('''
            CREATE TABLE applied_schemes (
              scheme_id TEXT PRIMARY KEY
            )
          ''');
        },
      );
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print("Error initializing sqflite: $e. Falling back to web database.");
      // Fallback to web state
      _isInitialized = true;
      notifyListeners();
    }
  }

  // ==========================================
  // 1. FARM FINANCE LEDGER (Transactions)
  // ==========================================

  Future<List<Map<String, dynamic>>> getTransactions() async {
    if (kIsWeb || _db == null) {
      return List.from(_webTransactions);
    }
    return await _db!.query('transactions', orderBy: 'date DESC');
  }

  Future<int> insertTransaction(Map<String, dynamic> row) async {
    if (kIsWeb || _db == null) {
      final newId = _webTransactions.length + 1;
      final newRow = Map<String, dynamic>.from(row)..['id'] = newId;
      _webTransactions.add(newRow);
      notifyListeners();
      return newId;
    }
    final id = await _db!.insert('transactions', row);
    notifyListeners();
    return id;
  }

  Future<int> deleteTransaction(int id) async {
    if (kIsWeb || _db == null) {
      _webTransactions.removeWhere((item) => item['id'] == id);
      notifyListeners();
      return 1;
    }
    final count = await _db!.delete('transactions', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
    return count;
  }

  // ==========================================
  // 2. HARVEST INVENTORY
  // ==========================================

  Future<List<Map<String, dynamic>>> getInventory() async {
    if (kIsWeb || _db == null) {
      return List.from(_webInventory);
    }
    return await _db!.query('inventory', orderBy: 'date DESC');
  }

  Future<int> insertInventory(Map<String, dynamic> row) async {
    if (kIsWeb || _db == null) {
      final newId = _webInventory.length + 1;
      final newRow = Map<String, dynamic>.from(row)..['id'] = newId;
      _webInventory.add(newRow);
      notifyListeners();
      return newId;
    }
    final id = await _db!.insert('inventory', row);
    notifyListeners();
    return id;
  }

  Future<int> updateInventory(int id, Map<String, dynamic> row) async {
    if (kIsWeb || _db == null) {
      final index = _webInventory.indexWhere((item) => item['id'] == id);
      if (index != -1) {
        _webInventory[index] = Map<String, dynamic>.from(row)..['id'] = id;
        notifyListeners();
        return 1;
      }
      return 0;
    }
    final count = await _db!.update('inventory', row, where: 'id = ?', whereArgs: [id]);
    notifyListeners();
    return count;
  }

  Future<int> deleteInventory(int id) async {
    if (kIsWeb || _db == null) {
      _webInventory.removeWhere((item) => item['id'] == id);
      notifyListeners();
      return 1;
    }
    final count = await _db!.delete('inventory', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
    return count;
  }

  // ==========================================
  // 3. FARMER PROFILE
  // ==========================================

  Future<Map<String, dynamic>> getProfile() async {
    if (kIsWeb || _db == null) {
      return Map<String, dynamic>.from(_webProfile);
    }
    final results = await _db!.query('profile');
    if (results.isNotEmpty) {
      return results.first;
    }
    return {
      'land_size': 1.0,
      'farmer_category': 'Marginal',
      'crops_grown': 'Apple',
      'district': 'Shopian'
    };
  }

  Future<void> saveProfile(Map<String, dynamic> profileData) async {
    if (kIsWeb || _db == null) {
      _webProfile['land_size'] = profileData['land_size'];
      _webProfile['farmer_category'] = profileData['farmer_category'];
      _webProfile['crops_grown'] = profileData['crops_grown'];
      _webProfile['district'] = profileData['district'];
      notifyListeners();
      return;
    }
    await _db!.update('profile', profileData);
    notifyListeners();
  }

  // ==========================================
  // 4. SCHEME DOCUMENT CHECKBOXES
  // ==========================================

  Future<List<String>> getCheckedDocuments(String schemeId) async {
    if (kIsWeb || _db == null) {
      return _webCompletedDocuments
          .where((key) => key.startsWith('${schemeId}_'))
          .map((key) => key.substring(schemeId.length + 1))
          .toList();
    }
    final results = await _db!.query(
      'document_ticks',
      where: 'scheme_id = ? AND is_checked = 1',
      whereArgs: [schemeId],
    );
    return results.map((row) => row['doc_name'] as String).toList();
  }

  Future<void> toggleDocumentCheck(String schemeId, String docName, bool checked) async {
    if (kIsWeb || _db == null) {
      final key = '${schemeId}_$docName';
      if (checked) {
        _webCompletedDocuments.add(key);
      } else {
        _webCompletedDocuments.remove(key);
      }
      notifyListeners();
      return;
    }

    final value = checked ? 1 : 0;
    await _db!.insert(
      'document_ticks',
      {'scheme_id': schemeId, 'doc_name': docName, 'is_checked': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyListeners();
  }

  // ==========================================
  // 5. APPLIED SCHEMES
  // ==========================================

  Future<List<String>> getAppliedSchemes() async {
    if (kIsWeb || _db == null) {
      return _webAppliedSchemes.toList();
    }
    final results = await _db!.query('applied_schemes');
    return results.map((row) => row['scheme_id'] as String).toList();
  }

  Future<void> toggleSchemeApplied(String schemeId, bool applied) async {
    if (kIsWeb || _db == null) {
      if (applied) {
        _webAppliedSchemes.add(schemeId);
      } else {
        _webAppliedSchemes.remove(schemeId);
      }
      notifyListeners();
      return;
    }

    if (applied) {
      await _db!.insert(
        'applied_schemes',
        {'scheme_id': schemeId},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } else {
      await _db!.delete(
        'applied_schemes',
        where: 'scheme_id = ?',
        whereArgs: [schemeId],
      );
    }
    notifyListeners();
  }

  // ==========================================
  // 6. SEEDED WHITELISTS & REPOSITORIES (Static Offline Data)
  // ==========================================

  // Pesticide Whitelist (Approved vs Unregistered)
  List<Map<String, dynamic>> getPesticideWhitelist() {
    return const [
      {
        'brand_name': 'Captan 50 WP',
        'reg_number': 'CIR-7821/2021',
        'manufacturer': 'Kashmir Agro Chemicals Ltd.',
        'chemical': 'Captan 50%',
        'crop': 'Apple',
        'use_case': 'Primary control for Apple Scab and rot disease.',
        'is_approved': 1
      },
      {
        'brand_name': 'Mancozeb 75 WP',
        'reg_number': 'CIR-9122/2022',
        'manufacturer': 'Valley Pesticides Ltd.',
        'chemical': 'Mancozeb 75%',
        'crop': 'Apple, Paddy',
        'use_case': 'Broad-spectrum contact fungicide protecting young leaves.',
        'is_approved': 1
      },
      {
        'brand_name': 'Hexaconazole 5 EC',
        'reg_number': 'CIR-3482/2020',
        'manufacturer': 'Sher-e-Kashmir Organics',
        'chemical': 'Hexaconazole 5%',
        'crop': 'Apple, Paddy',
        'use_case': 'Systemic control for Powdery Mildew and sheath blight.',
        'is_approved': 1
      },
      {
        'brand_name': 'Propiconazole 25 EC',
        'reg_number': 'CIR-2189/2023',
        'manufacturer': 'Pampore Bio-Chemicals',
        'chemical': 'Propiconazole 25%',
        'crop': 'Paddy, Walnut',
        'use_case': 'Fungicide targeting Paddy Blast and leaf spot.',
        'is_approved': 1
      },
      {
        'brand_name': 'Imidacloprid 17.8 SL',
        'reg_number': 'CIR-1102/2019',
        'manufacturer': 'North Horticulture Solutions',
        'chemical': 'Imidacloprid 17.8%',
        'crop': 'Walnut, Apple',
        'use_case': 'Sucking insect and aphid controller for walnut foliage.',
        'is_approved': 1
      },
    ];
  }

  // J&K Government Schemes Data
  List<Map<String, dynamic>> getSchemesList() {
    return const [
      {
        'id': 'pm_kisan',
        'name': 'PM-KISAN (Pradhan Mantri Kisan Samman Nidhi)',
        'description': 'A central sector scheme providing direct financial income support of ₹6,000 per year in three equal installments to cultivable landholding farmer families across India, securing basic inputs.',
        'min_land': 0.0,
        'max_land': 2.0,
        'categories': 'Marginal, Small',
        'crops': 'Apple, Saffron, Paddy, Walnut',
        'documents': [
          'Aadhaar Card copy',
          'Land Registry Deed (Khatauni / Revenue Papers)',
          'Active Bank Passbook (linked with Aadhaar)',
          'Self-Declaration Form'
        ],
        'official_contact': 'pmkisan-ict@gov.in / Helpline: 155261',
        'portal_url': 'https://pmkisan.gov.in'
      },
      {
        'id': 'kcc',
        'name': 'Kisan Credit Card (KCC)',
        'description': 'Provides a single-window cash credit loan to farmers for their cultivation expenses, crop maintenance, and storage costs at highly subsidized interest rates (4% after prompt repayment subvention).',
        'min_land': 0.0,
        'max_land': 100.0,
        'categories': 'Marginal, Small, General',
        'crops': 'Apple, Saffron, Paddy, Walnut',
        'documents': [
          'Aadhaar or Voter ID Card',
          'Land Revenue record certificate from Patwari',
          'No-Outstanding loan certificate from local banks',
          '2 Passport size photographs'
        ],
        'official_contact': 'Nearest J&K Bank branch / Cooperative Bank representative',
        'portal_url': 'https://www.jkbank.com'
      },
      {
        'id': 'horti_subsidy',
        'name': 'Horticulture Area-Expansion Subsidy',
        'description': 'Provides a 50% capital subsidy for establishing new high-density fruit orchards (primarily apple, pear, and cherry) or purchasing high-yielding plant stock to replace old low-yield orchards.',
        'min_land': 0.1,
        'max_land': 1.0,
        'categories': 'Marginal, Small',
        'crops': 'Apple, Walnut',
        'documents': [
          'Land Suitability Certificate from Horticulture Dev. Officer',
          'Soil and Water analysis report',
          'Revenue Record (Khasra Girdawari)',
          'Aadhaar and Horticulture Farmer Card'
        ],
        'official_contact': 'District Horticulture Officer (DHO) / Chief Horticulture Officer J&K',
        'portal_url': 'http://www.hortijmu.jk.gov.in'
      },
      {
        'id': 'saffron_support',
        'name': 'Saffron Support Scheme (IIKSTC)',
        'description': 'Infrastructure, branding, and cold-storage support provided through the India International Kashmir Saffron Trading Centre (IIKSTC) to secure authentic Pampore Saffron tags and prevent adulteration.',
        'min_land': 0.05,
        'max_land': 5.0,
        'categories': 'Marginal, Small, General',
        'crops': 'Saffron',
        'documents': [
          'Saffron Grower Registration Card',
          'Land ownership document (showing Saffron area under cultivation)',
          'Aadhaar Card',
          'Soil Health card issued by IIKSTC Pampore'
        ],
        'official_contact': 'IIKSTC office Pampore / Director Agriculture Kashmir',
        'portal_url': 'http://www.diragrikmr.nic.in'
      }
    ];
  }

  // Cold Storage Godown Registry
  List<Map<String, dynamic>> getColdStorages() {
    return const [
      {
        'id': 'storage_1',
        'name': 'Shopian Cold Chain Logistics',
        'location': 'Shopian (Bata-pora)',
        'lat': 33.7200,
        'lng': 74.8300,
        'crop_specialty': 'Apple',
        'price_per_unit_weekly': 18.0, // Rs per Box per week
        'unit_name': 'box',
        'capacity_total': 150000,
        'capacity_used': 120000,
      },
      {
        'id': 'storage_2',
        'name': 'Sopore Fruit Union CA Store',
        'location': 'Sopore Mandi Bypass',
        'lat': 34.3000,
        'lng': 74.4700,
        'crop_specialty': 'Apple',
        'price_per_unit_weekly': 20.0,
        'unit_name': 'box',
        'capacity_total': 200000,
        'capacity_used': 185000,
      },
      {
        'id': 'storage_3',
        'name': 'Pampore Saffron Spices Godown',
        'location': 'Pampore National Highway',
        'lat': 34.0200,
        'lng': 74.9300,
        'crop_specialty': 'Saffron',
        'price_per_unit_weekly': 5.0, // Rs per Kg per week
        'unit_name': 'kg',
        'capacity_total': 50000,
        'capacity_used': 12000,
      },
      {
        'id': 'storage_4',
        'name': 'Lassipora Industrial CA Storage',
        'location': 'Lassipora SIDCO Estate',
        'lat': 33.7900,
        'lng': 74.9000,
        'crop_specialty': 'Apple, Walnut',
        'price_per_unit_weekly': 22.0,
        'unit_name': 'box',
        'capacity_total': 300000,
        'capacity_used': 140000,
      },
      {
        'id': 'storage_5',
        'name': 'Parimpora Fruit Market Godowns',
        'location': 'Parimpora Mandi, Srinagar',
        'lat': 34.0900,
        'lng': 74.7700,
        'crop_specialty': 'Apple, Paddy',
        'price_per_unit_weekly': 21.0,
        'unit_name': 'box',
        'capacity_total': 100000,
        'capacity_used': 88000,
      }
    ];
  }

  // Seeded Mandi Market Prices
  List<Map<String, dynamic>> getMandiPrices() {
    return const [
      {
        'crop': 'Apple',
        'mandi': 'Sopore Fruit Mandi',
        'price': 850.0, // per box
        'unit': 'box'
      },
      {
        'crop': 'Apple',
        'mandi': 'Parimpora Mandi (Srinagar)',
        'price': 920.0,
        'unit': 'box'
      },
      {
        'crop': 'Apple',
        'mandi': 'Narwal Mandi (Jammu)',
        'price': 1050.0,
        'unit': 'box'
      },
      {
        'crop': 'Saffron',
        'mandi': 'Pampore IIKSTC Mandi',
        'price': 220.0, // per gram (2.2L per kg)
        'unit': 'gram'
      },
      {
        'crop': 'Paddy',
        'mandi': 'Anantnag Mandi',
        'price': 2200.0, // per quintal
        'unit': 'quintal'
      },
      {
        'crop': 'Walnut',
        'mandi': 'Kupwara Mandi',
        'price': 280.0, // per kg
        'unit': 'kg'
      },
      {
        'crop': 'Walnut',
        'mandi': 'Srinagar Mandi',
        'price': 340.0, // per kg
        'unit': 'kg'
      }
    ];
  }
}
