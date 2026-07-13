import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FarmCalendarScreen extends StatefulWidget {
  const FarmCalendarScreen({super.key});

  @override
  State<FarmCalendarScreen> createState() => _FarmCalendarScreenState();
}

class _FarmCalendarScreenState extends State<FarmCalendarScreen> {
  DateTime _selectedMonth = DateTime.now();
  DateTime? _selectedDay;
  final List<FarmTask> _tasks = _generateDefaultTasks();

  @override
  Widget build(BuildContext context) {
    final tasksForDay = _selectedDay == null
        ? <FarmTask>[]
        : _tasks.where((t) => _isSameDay(t.date, _selectedDay!)).toList();
    final upcomingTasks = _tasks
        .where((t) => t.date.isAfter(DateTime.now().subtract(const Duration(days: 1))))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      body: Column(
        children: [
          // ── Month header ────────────────────────────────────────────────
          _buildMonthHeader(),
          // ── Mini calendar grid ──────────────────────────────────────────
          _buildCalendarGrid(),
          const Divider(height: 1),
          // ── Task list ───────────────────────────────────────────────────
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    labelColor: const Color(0xFF1E5631),
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: const Color(0xFF1E5631),
                    tabs: [
                      Tab(
                        text: _selectedDay == null
                            ? 'Select a day'
                            : DateFormat('d MMM').format(_selectedDay!),
                        icon: const Icon(Icons.today, size: 16),
                      ),
                      const Tab(text: 'Upcoming', icon: Icon(Icons.schedule, size: 16)),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildTaskList(tasksForDay),
                        _buildTaskList(upcomingTasks.take(20).toList()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTaskDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
        backgroundColor: const Color(0xFF1E5631),
        foregroundColor: Colors.white,
      ),
    );
  }

  // ── Month navigation header ────────────────────────────────────────────────
  Widget _buildMonthHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: const Color(0xFF1E5631),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: Colors.white),
            onPressed: () => setState(() {
              _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
              _selectedDay = null;
            }),
          ),
          Text(
            DateFormat('MMMM yyyy').format(_selectedMonth),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: Colors.white),
            onPressed: () => setState(() {
              _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
              _selectedDay = null;
            }),
          ),
        ],
      ),
    );
  }

  // ── Calendar grid ──────────────────────────────────────────────────────────
  Widget _buildCalendarGrid() {
    final firstDay = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    // Sunday = 0, so startOffset is weekday (Mon=1..Sun=7), adjust to Sun-start
    final startOffset = (firstDay.weekday % 7); // 0=Sun, 1=Mon...

    final dayHeaders = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        children: [
          // Day-of-week headers
          Row(
            children: dayHeaders.map((d) {
              return Expanded(
                child: Center(
                  child: Text(d,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade500,
                      )),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 4),
          // Day cells
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.0,
            ),
            itemCount: startOffset + daysInMonth,
            itemBuilder: (context, index) {
              if (index < startOffset) return const SizedBox.shrink();
              final day = index - startOffset + 1;
              final date = DateTime(_selectedMonth.year, _selectedMonth.month, day);
              final isToday = _isSameDay(date, DateTime.now());
              final isSelected = _selectedDay != null && _isSameDay(date, _selectedDay!);
              final hasTask = _tasks.any((t) => _isSameDay(t.date, date));

              return GestureDetector(
                onTap: () => setState(() => _selectedDay = date),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF1E5631)
                        : (isToday ? Colors.amber.shade100 : Colors.transparent),
                    borderRadius: BorderRadius.circular(8),
                    border: isToday && !isSelected
                        ? Border.all(color: Colors.amber.shade600)
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isToday || isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                      if (hasTask)
                        Positioned(
                          bottom: 3,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.amber : const Color(0xFF1E5631),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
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

  // ── Task list ──────────────────────────────────────────────────────────────
  Widget _buildTaskList(List<FarmTask> tasks) {
    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            const Text('No tasks for this day.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 4),
            const Text('Tap + to add a farm task', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return _buildTaskCard(task);
      },
    );
  }

  Widget _buildTaskCard(FarmTask task) {
    final color = _taskTypeColor(task.type);
    final isPast = task.date.isBefore(DateTime.now().subtract(const Duration(hours: 1)));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
      ),
      child: Row(
        children: [
          // Left colored strip
          Container(
            width: 5,
            height: 80,
            decoration: BoxDecoration(
              color: isPast ? Colors.grey.shade300 : color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isPast ? Colors.grey : color).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(task.icon, color: isPast ? Colors.grey : color, size: 20),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isPast ? Colors.grey : Colors.black87,
                      decoration: task.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    task.description,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 11, color: Colors.grey.shade400),
                      const SizedBox(width: 3),
                      Text(
                        DateFormat('d MMM, hh:mm a').format(task.date),
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Done checkbox
          Checkbox(
            value: task.isDone,
            activeColor: const Color(0xFF1E5631),
            onChanged: (val) {
              setState(() {
                final idx = _tasks.indexOf(task);
                if (idx != -1) {
                  _tasks[idx] = task.copyWith(isDone: val ?? false);
                }
              });
            },
          ),
        ],
      ),
    );
  }

  // ── Add Task Dialog ────────────────────────────────────────────────────────
  void _showAddTaskDialog() {
    String taskType = 'Irrigation';
    String title = '';
    String description = '';
    DateTime selectedDate = _selectedDay ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Add Farm Task'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Task type dropdown
                    DropdownButtonFormField<String>(
                      value: taskType,
                      decoration: const InputDecoration(labelText: 'Task Type'),
                      items: FarmTask.taskTypes.map((type) {
                        return DropdownMenuItem(value: type, child: Text(type));
                      }).toList(),
                      onChanged: (val) => setModalState(() => taskType = val ?? 'Irrigation'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Task Title'),
                      onChanged: (val) => title = val,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Notes (optional)'),
                      maxLines: 2,
                      onChanged: (val) => description = val,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(DateFormat('d MMM yyyy').format(selectedDate),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2025),
                              lastDate: DateTime(2027),
                            );
                            if (picked != null) setModalState(() => selectedDate = picked);
                          },
                          child: const Text('Change Date'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.pop(ctx),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E5631),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (title.trim().isEmpty) return;
                    setState(() {
                      _tasks.add(FarmTask(
                        title: title.trim(),
                        description: description.trim(),
                        date: selectedDate,
                        type: taskType,
                      ));
                      _selectedDay = selectedDate;
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Color _taskTypeColor(String type) {
    switch (type) {
      case 'Irrigation': return Colors.blue;
      case 'Spraying': return Colors.green;
      case 'Fertilizer': return Colors.orange;
      case 'Harvesting': return Colors.red;
      case 'Sowing': return Colors.teal;
      case 'Market Visit': return Colors.purple;
      default: return Colors.grey;
    }
  }

  static List<FarmTask> _generateDefaultTasks() {
    final now = DateTime.now();
    return [
      FarmTask(
        title: 'Apple Orchard Irrigation',
        description: 'Irrigate upper block (1.5 kanals). Use drip for 3 hours.',
        date: DateTime(now.year, now.month, now.day).add(const Duration(days: 1, hours: 6)),
        type: 'Irrigation',
      ),
      FarmTask(
        title: 'Hexaconazole Spray - Powdery Mildew',
        description: 'Apply 10ml/10L water ratio. Check weather before spray.',
        date: DateTime(now.year, now.month, now.day).add(const Duration(days: 3, hours: 7)),
        type: 'Spraying',
      ),
      FarmTask(
        title: 'Sopore Mandi Price Check',
        description: 'Verify current rates and decide when to sell stored apple boxes.',
        date: DateTime(now.year, now.month, now.day).add(const Duration(days: 5, hours: 8)),
        type: 'Market Visit',
      ),
      FarmTask(
        title: 'Urea Top-Dressing',
        description: '25 kg/kanal for apple trees. Apply after light irrigation.',
        date: DateTime(now.year, now.month, now.day).add(const Duration(days: 7, hours: 9)),
        type: 'Fertilizer',
      ),
      FarmTask(
        title: 'Apple Harvest - Lower Block',
        description: 'Begin harvest when seeds are dark brown. Target early morning.',
        date: DateTime(now.year, now.month, now.day).add(const Duration(days: 12, hours: 5)),
        type: 'Harvesting',
      ),
      FarmTask(
        title: 'Saffron Bed Irrigation',
        description: 'Light pre-sowing irrigation for corm emergence. 30 min flood.',
        date: DateTime(now.year, now.month, now.day).add(const Duration(days: 15, hours: 6)),
        type: 'Irrigation',
        isDone: false,
      ),
      FarmTask(
        title: 'Captan Scab Prevention Spray',
        description: 'Pre-pink spray. Mix 25g/10L. Cover all leaf undersides.',
        date: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2, hours: 1)),
        type: 'Spraying',
        isDone: true,
      ),
    ];
  }
}

// ── Data model ─────────────────────────────────────────────────────────────

class FarmTask {
  final String title;
  final String description;
  final DateTime date;
  final String type;
  final bool isDone;

  static const taskTypes = [
    'Irrigation',
    'Spraying',
    'Fertilizer',
    'Harvesting',
    'Sowing',
    'Market Visit',
    'Other',
  ];

  const FarmTask({
    required this.title,
    required this.description,
    required this.date,
    required this.type,
    this.isDone = false,
  });

  FarmTask copyWith({bool? isDone}) => FarmTask(
        title: title,
        description: description,
        date: date,
        type: type,
        isDone: isDone ?? this.isDone,
      );

  IconData get icon {
    switch (type) {
      case 'Irrigation': return Icons.water;
      case 'Spraying': return Icons.sanitizer;
      case 'Fertilizer': return Icons.grass;
      case 'Harvesting': return Icons.agriculture;
      case 'Sowing': return Icons.local_florist;
      case 'Market Visit': return Icons.store;
      default: return Icons.check_circle_outline;
    }
  }
}
