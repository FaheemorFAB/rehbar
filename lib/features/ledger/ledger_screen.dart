import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../services/database_service.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // Transaction Filters
  String _selectedCropFilter = 'All';
  DateTimeRange? _selectedDateRange;

  final List<String> _crops = ['Apple', 'Saffron', 'Paddy', 'Walnut'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
              Tab(icon: Icon(Icons.receipt_long), text: "Transactions"),
              Tab(icon: Icon(Icons.inventory_2), text: "Inventory Stock"),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTransactionsTab(db),
          _buildInventoryTab(db),
        ],
      ),
    );
  }

  // =========================================================================
  // TRANSACTIONS SUB-TAB
  // =========================================================================
  Widget _buildTransactionsTab(DatabaseService db) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: db.getTransactions(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final txs = snapshot.data!;

        // Apply filters
        final filteredTxs = txs.where((tx) {
          final matchesCrop = _selectedCropFilter == 'All' || tx['crop'] == _selectedCropFilter;
          bool matchesDate = true;
          if (_selectedDateRange != null) {
            final txDate = DateTime.tryParse(tx['date']) ?? DateTime.now();
            matchesDate = txDate.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) &&
                txDate.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
          }
          return matchesCrop && matchesDate;
        }).toList();

        // Calculate stats
        double totalSales = 0;
        double totalExpenses = 0;
        for (var tx in filteredTxs) {
          final amt = (tx['amount'] as num).toDouble();
          if (tx['type'] == 'Sale') {
            totalSales += amt;
          } else {
            totalExpenses += amt;
          }
        }
        final balance = totalSales - totalExpenses;

        return Scaffold(
          body: Column(
            children: [
              // 1. Transaction Stats & Filters Box
              Container(
                color: Colors.grey.shade100,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    // Balance metrics
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatCard("Sales", totalSales, Colors.green),
                        _buildStatCard("Expenses", totalExpenses, Colors.red),
                        _buildStatCard("Balance", balance, balance >= 0 ? Colors.green.shade800 : Colors.red.shade800, isBold: true),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Filters row
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedCropFilter,
                            decoration: const InputDecoration(
                              labelText: "Filter by Crop",
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(),
                            ),
                            items: ['All', ..._crops].map((crop) {
                              return DropdownMenuItem(value: crop, child: Text(crop));
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedCropFilter = val ?? 'All';
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.date_range, size: 16),
                          label: Text(
                            _selectedDateRange == null 
                                ? "Date Range" 
                                : "${DateFormat('d/M').format(_selectedDateRange!.start)}-${DateFormat('d/M').format(_selectedDateRange!.end)}",
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () async {
                            final picked = await showDateRangePicker(
                              context: context,
                              firstDate: DateTime(2025),
                              lastDate: DateTime(2027),
                              initialDateRange: _selectedDateRange,
                            );
                            if (picked != null) {
                              setState(() {
                                _selectedDateRange = picked;
                              });
                            }
                          },
                        ),
                        if (_selectedDateRange != null || _selectedCropFilter != 'All')
                          IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              setState(() {
                                _selectedCropFilter = 'All';
                                _selectedDateRange = null;
                              });
                            },
                          )
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Transaction List
              Expanded(
                child: filteredTxs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            const Text("No transactions recorded.", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredTxs.length,
                        itemBuilder: (context, index) {
                          final tx = filteredTxs[index];
                          final date = DateTime.tryParse(tx['date']) ?? DateTime.now();
                          final isSale = tx['type'] == 'Sale';
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isSale ? Colors.green.shade50 : Colors.red.shade50,
                                child: Icon(
                                  isSale ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: isSale ? Colors.green : Colors.red,
                                ),
                              ),
                              title: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("${tx['crop']} - ${tx['type']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text(
                                    "${isSale ? '+' : '-'} ₹${tx['amount']}",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isSale ? Colors.green.shade700 : Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (tx['vendor'] != null && tx['vendor'].toString().isNotEmpty)
                                    Text("Vendor/Buyer: ${tx['vendor']}", style: const TextStyle(fontSize: 12)),
                                  if (tx['note'] != null && tx['note'].toString().isNotEmpty)
                                    Text("Note: ${tx['note']}", style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                                  Text(DateFormat('dd MMM yyyy • hh:mm a').format(date), style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                                onPressed: () {
                                  db.deleteTransaction(tx['id']);
                                },
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            heroTag: "tx_add",
            child: const Icon(Icons.add),
            onPressed: () => _showAddTransactionDialog(db),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String title, double amount, Color color, {bool isBold = false}) {
    return Column(
      children: [
        Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
        const SizedBox(height: 2),
        Text(
          "₹${amount.toStringAsFixed(0)}",
          style: TextStyle(
            fontSize: 15,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // INVENTORY SUB-TAB
  // =========================================================================
  Widget _buildInventoryTab(DatabaseService db) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: db.getInventory(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snapshot.data!;

        return Scaffold(
          body: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      const Text("Inventory is empty. Log your harvest!", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final date = DateTime.tryParse(item['date']) ?? DateTime.now();
                    final statusColor = _getInventoryStatusColor(item['status']);

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.amber.shade50,
                          child: const Icon(Icons.agriculture, color: Colors.amber),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "${item['crop']} Harvest",
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: statusColor),
                              ),
                              child: Text(
                                item['status'],
                                style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold),
                              ),
                            )
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Quantity: ${item['quantity']} ${item['unit']}",
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            Text(
                              "Harvested: ${DateFormat('dd MMM yyyy').format(date)}",
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 20),
                              onPressed: () => _showAddInventoryDialog(db, existingRow: item),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                              onPressed: () {
                                db.deleteInventory(item['id']);
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            heroTag: "inv_add",
            child: const Icon(Icons.add_home_work),
            onPressed: () => _showAddInventoryDialog(db),
          ),
        );
      },
    );
  }

  Color _getInventoryStatusColor(String status) {
    switch (status) {
      case 'Sold':
        return Colors.green;
      case 'Stored':
        return Colors.blue;
      case 'Unsold':
      default:
        return Colors.orange;
    }
  }

  // =========================================================================
  // DIALOG FORM METHODS
  // =========================================================================

  // Transaction Input Modal Form
  void _showAddTransactionDialog(DatabaseService db) {
    showDialog(
      context: context,
      builder: (ctx) {
        String type = 'Sale';
        String crop = _crops.first;
        final amountController = TextEditingController();
        final vendorController = TextEditingController();
        final noteController = TextEditingController();
        DateTime selectedDate = DateTime.now();

        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text("Record Transaction"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Type Selection
                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(labelText: "Type"),
                      items: const [
                        DropdownMenuItem(value: 'Sale', child: Text("Sale (Income)")),
                        DropdownMenuItem(value: 'Expense', child: Text("Expense")),
                      ],
                      onChanged: (val) => setModalState(() => type = val ?? 'Sale'),
                    ),
                    const SizedBox(height: 8),
                    // Crop Selection
                    DropdownButtonFormField<String>(
                      value: crop,
                      decoration: const InputDecoration(labelText: "Crop"),
                      items: _crops.map((c) {
                        return DropdownMenuItem(value: c, child: Text(c));
                      }).toList(),
                      onChanged: (val) => setModalState(() => crop = val ?? _crops.first),
                    ),
                    const SizedBox(height: 8),
                    // Amount Field
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Amount (₹)",
                        hintText: "e.g. 5000",
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Vendor
                    TextField(
                      controller: vendorController,
                      decoration: InputDecoration(
                        labelText: type == 'Sale' ? "Buyer / Mandi" : "Vendor / Retailer",
                        hintText: "e.g. Sopore Mandi",
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Note
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(labelText: "Optional Note"),
                    ),
                    const SizedBox(height: 12),
                    // Date selection
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}"),
                        TextButton(
                          child: const Text("Change Date"),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2025),
                              lastDate: DateTime(2027),
                            );
                            if (picked != null) {
                              setModalState(() => selectedDate = picked);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text("Cancel"),
                  onPressed: () => Navigator.pop(ctx),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E5631), foregroundColor: Colors.white),
                  onPressed: () {
                    final amt = double.tryParse(amountController.text);
                    if (amt == null || amt <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Please enter a valid amount")),
                      );
                      return;
                    }
                    db.insertTransaction({
                      'date': selectedDate.toIso8601String(),
                      'type': type,
                      'crop': crop,
                      'amount': amt,
                      'vendor': vendorController.text,
                      'note': noteController.text,
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Harvest Inventory Input Modal Form (Creates & Updates)
  void _showAddInventoryDialog(DatabaseService db, {Map<String, dynamic>? existingRow}) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isEdit = existingRow != null;
        String crop = isEdit ? existingRow['crop'] : _crops.first;
        String unit = isEdit ? existingRow['unit'] : 'box';
        String status = isEdit ? existingRow['status'] : 'Unsold';
        final qtyController = TextEditingController(text: isEdit ? existingRow['quantity'].toString() : '');
        DateTime selectedDate = isEdit ? DateTime.parse(existingRow['date']) : DateTime.now();

        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text(isEdit ? "Edit Harvest Inventory" : "Add Harvest Stock"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Crop selection
                    DropdownButtonFormField<String>(
                      value: crop,
                      decoration: const InputDecoration(labelText: "Crop"),
                      items: _crops.map((c) {
                        return DropdownMenuItem(value: c, child: Text(c));
                      }).toList(),
                      onChanged: (val) => setModalState(() => crop = val ?? _crops.first),
                    ),
                    const SizedBox(height: 8),
                    // Quantity
                    TextField(
                      controller: qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Harvested Quantity",
                        hintText: "e.g. 40",
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Unit selection
                    DropdownButtonFormField<String>(
                      value: unit,
                      decoration: const InputDecoration(labelText: "Unit"),
                      items: const [
                        DropdownMenuItem(value: 'box', child: Text("Boxes (standard)")),
                        DropdownMenuItem(value: 'kg', child: Text("Kilograms (Kgs)")),
                        DropdownMenuItem(value: 'quintal', child: Text("Quintals")),
                      ],
                      onChanged: (val) => setModalState(() => unit = val ?? 'box'),
                    ),
                    const SizedBox(height: 8),
                    // Status selection
                    DropdownButtonFormField<String>(
                      value: status,
                      decoration: const InputDecoration(labelText: "Storage Status"),
                      items: const [
                        DropdownMenuItem(value: 'Unsold', child: Text("Unsold / On-Farm")),
                        DropdownMenuItem(value: 'Stored', child: Text("Stored in Warehouse")),
                        DropdownMenuItem(value: 'Sold', child: Text("Sold")),
                      ],
                      onChanged: (val) => setModalState(() => status = val ?? 'Unsold'),
                    ),
                    const SizedBox(height: 12),
                    // Date
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}"),
                        TextButton(
                          child: const Text("Change Date"),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2025),
                              lastDate: DateTime(2027),
                            );
                            if (picked != null) {
                              setModalState(() => selectedDate = picked);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text("Cancel"),
                  onPressed: () => Navigator.pop(ctx),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E5631), foregroundColor: Colors.white),
                  onPressed: () {
                    final qty = double.tryParse(qtyController.text);
                    if (qty == null || qty <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Please enter a valid quantity")),
                      );
                      return;
                    }

                    final row = {
                      'date': selectedDate.toIso8601String(),
                      'crop': crop,
                      'quantity': qty,
                      'unit': unit,
                      'status': status,
                    };

                    if (isEdit) {
                      db.updateInventory(existingRow['id'], row);
                    } else {
                      db.insertInventory(row);
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
