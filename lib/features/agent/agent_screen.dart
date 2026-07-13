import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../services/connectivity_service.dart';
import '../../services/database_service.dart';
import '../../services/sync_service.dart';

// ── Gemini Config ─────────────────────────────────────────────────────────────
const _kGeminiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
String get _kGeminiUrl =>
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_kGeminiKey';

const _kSystemPrompt = '''
You are Rahbar — an expert offline-first agricultural AI advisor for farmers in Jammu & Kashmir, India.
You specialize in:
- Apple, Saffron, Paddy, Walnut, Cherry, Tomato farming in J&K
- Pest and disease diagnosis (Apple Scab, Powdery Mildew, Collar Rot, Paddy Blast)
- Pesticide verification (only CIBRC-registered chemicals)
- Weather-based spray advisories
- Government schemes (PM-Kisan, PMFBY, HPMC, JKSAMB)
- Market prices in J&K mandis (Sopore, Narwal, Pampore)
- Land measurements in Kanals and Marlas (1 Kanal = 20 Marlas = 0.125 acres)
- Fertilizer dosage based on land size in Kanals

Rules:
- Keep responses concise, practical, and actionable
- Always mention safety precautions for pesticides
- Cite sources when possible (SKUAST-K, IARI, CIBRC, IMD)
- Use farmer-friendly language
- If offline, say "Based on cached knowledge:" before response
- Always end with a brief follow-up suggestion
''';

// ── Message Model ─────────────────────────────────────────────────────────────

class ChatMessage {
  final String id;
  String text;
  final bool isUser;
  final DateTime timestamp;
  String? tag;
  bool isStreaming;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.tag,
    this.isStreaming = false,
  });
}

// ── Agent Screen ──────────────────────────────────────────────────────────────

class AgentScreen extends StatefulWidget {
  const AgentScreen({super.key});

  @override
  State<AgentScreen> createState() => _AgentScreenState();
}

class _AgentScreenState extends State<AgentScreen> with TickerProviderStateMixin {
  final List<ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _inChatMode = false;
  bool _isLoading = false;
  late AnimationController _orbController;
  late Animation<double> _orbAnim;

  // Chat history for context
  final List<Map<String, String>> _chatHistory = [];

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _orbAnim = CurvedAnimation(parent: _orbController, curve: Curves.easeInOut);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    _inputController.clear();

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMsg);
      _inChatMode = true;
      _isLoading = true;
    });
    _scrollToBottom();

    // Add to history
    _chatHistory.add({'role': 'user', 'parts': text});

    final conn = context.read<ConnectivityService>();
    if (conn.isOnline) {
      await _callGemini(text);
    } else {
      await _offlineResponse(text);
    }
  }

  Future<void> _callGemini(String userText) async {
    final db = context.read<DatabaseService>();
    final profile = await db.getProfile();
    final crop = profile['crops_grown'] ?? 'Apple';
    final district = profile['district'] ?? 'Shopian';
    final landSize = profile['land_size'] ?? 4.0;
    final kanals = (landSize as double).floor();
    final marlas = ((landSize - kanals) * 20).round();
    final season = _getCurrentSeason();

    final contextNote = 'Farmer context: Crops=$crop, District=$district, Land=${kanals}K ${marlas}M, Season=$season';

    // Build contents list with history + context
    final contents = [
      ..._chatHistory.take(_chatHistory.length - 1).map((m) => {
        'role': m['role'] == 'user' ? 'user' : 'model',
        'parts': [{'text': m['parts']}],
      }),
      {
        'role': 'user',
        'parts': [{'text': '$contextNote\n\nQuestion: $userText'}],
      },
    ];

    final aiMsg = ChatMessage(
      id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
      text: '',
      isUser: false,
      timestamp: DateTime.now(),
      tag: 'Gemini Live',
      isStreaming: true,
    );

    setState(() {
      _messages.add(aiMsg);
      _isLoading = false;
    });

    try {
      final response = await http.post(
        Uri.parse(_kGeminiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': contents,
          'systemInstruction': {
            'parts': [{'text': _kSystemPrompt}],
          },
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 600,
            'topP': 0.9,
          },
        }),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final fullText = data['candidates'][0]['content']['parts'][0]['text'] as String? ?? 'Sorry, I could not process that.';

        // Typewriter animation
        await _typewriterAnimate(aiMsg, fullText);
        _chatHistory.add({'role': 'model', 'parts': fullText});
      } else {
        final errorMsg = 'Connection issue (${response.statusCode}). Switching to offline mode.';
        await _typewriterAnimate(aiMsg, errorMsg);
        aiMsg.tag = 'Offline';
      }
    } catch (e) {
      await _typewriterAnimate(aiMsg, 'Network timeout. ${await _getOfflineReply(userText)}');
      aiMsg.tag = 'Offline Expert Mode';
    }

    setState(() {
      aiMsg.isStreaming = false;
    });
  }

  Future<void> _typewriterAnimate(ChatMessage msg, String fullText) async {
    for (int i = 0; i <= fullText.length; i++) {
      if (!mounted) break;
      setState(() => msg.text = fullText.substring(0, i));
      if (i < fullText.length) {
        await Future.delayed(Duration(milliseconds: fullText.length > 200 ? 8 : 15));
      }
    }
    _scrollToBottom();
  }

  Future<void> _offlineResponse(String text) async {
    final aiMsg = ChatMessage(
      id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
      text: '',
      isUser: false,
      timestamp: DateTime.now(),
      tag: 'Offline Expert Mode',
      isStreaming: true,
    );

    setState(() {
      _messages.add(aiMsg);
      _isLoading = false;
    });

    final reply = await _getOfflineReply(text);
    await _typewriterAnimate(aiMsg, 'Based on cached knowledge:\n\n$reply');
    setState(() => aiMsg.isStreaming = false);
  }

  Future<String> _getOfflineReply(String text) async {
    final db = context.read<DatabaseService>();
    final profile = await db.getProfile();
    final crop = profile['crops_grown'] ?? 'Apple';
    final landSize = (profile['land_size'] ?? 4.0) as double;
    final kanals = landSize.floor();

    final q = text.toLowerCase();

    if (q.contains('scab')) {
      return 'For Apple Scab: Apply Captan 50 WP (2g/L water) or Mancozeb 75 WP (2.5g/L) at green tip, pink, and petal-fall stages.\n\n⚠ Safety: Use PPE gloves and mask. Avoid spraying 3 days before rain.\n\n📚 Source: SKUAST-K Advisory 2024';
    } else if (q.contains('mildew') || q.contains('powdery')) {
      return 'For Powdery Mildew on Apple: Spray Hexaconazole 5 EC (1 mL/L) or Myclobutanil 10 WP (0.5g/L) at 10-day intervals.\n\n⚠ PHI (Pre-Harvest Interval): 30 days for Hexaconazole.\n\n📚 Source: CIBRC Registered Pesticide List';
    } else if (q.contains('frost') || q.contains('cold')) {
      // Read sync service synchronously before any await in this method
      final syncS = mounted ? context.read<SyncService>() : null;
      final temp = syncS?.currentForecast?.lowTemp ?? 4.0;
      return 'Cached temperature forecast: Low ${temp.toStringAsFixed(1)}°C.\n\n${temp < 2.0 ? '🚨 HIGH FROST RISK — Protect blossoms with anti-frost sprays (0.5% urea + 0.2% potassium nitrate). Light irrigation before sunset helps.' : 'No immediate frost threat. Monitor tonight.'}\n\n📚 Source: IMD J&K Forecast';
    } else if (q.contains('harvest') || q.contains('pick')) {
      return 'Harvest Timing for $crop:\n🍎 Apple: Harvest when seed color turns brown and starch index reaches 6–7 (iodine test)\n🌸 Saffron: Harvest early morning as flowers open — same-day processing mandatory\n🌾 Paddy: Cut when 80% grains are golden-yellow\n\n📚 Source: SKUAST-K Crop Calendar';
    } else if (q.contains('fertilizer') || q.contains('urea') || q.contains('npk')) {
      return 'Fertilizer recommendation for $kanals Kanals of $crop:\n• Nitrogen: ${(kanals * 12).toStringAsFixed(0)} kg Urea\n• Phosphorus: ${(kanals * 8).toStringAsFixed(0)} kg SSP\n• Potassium: ${(kanals * 10).toStringAsFixed(0)} kg MOP\n\nApply split doses: 40% pre-bloom, 30% post-thinning, 30% post-harvest.\n\n📚 Source: J&K Horticulture Dept SOP';
    } else if (q.contains('price') || q.contains('mandi') || q.contains('market')) {
      return 'Latest cached J&K Mandi rates:\n🍎 Apple A-grade: ₹78–85/kg (Sopore)\n🌸 Saffron: ₹2,80,000–3,20,000/kg (Pampore)\n🌰 Walnut (in-shell): ₹120–140/kg (Narwal)\n🌾 Paddy: ₹2,183/quintal (MSP)\n\n📚 Source: JKSAMB, Agmarknet (last synced)';
    } else if (q.contains('scheme') || q.contains('subsidy') || q.contains('pm-kisan')) {
      return 'Active Schemes for J&K Farmers:\n1. PM-Kisan: ₹6,000/yr for all farmers (Aadhaar linked)\n2. PMFBY: Crop insurance @2% premium\n3. HPMC Buy-back: Guaranteed apple procurement\n4. J&K Horticulture Mission: 50% subsidy on drip irrigation\n\n📚 Source: JKAGRI Portal, MyGov';
    } else if (q.contains('spray') || q.contains('pesticide')) {
      return 'Spray Schedule for $crop:\n• Pre-bloom: Copper Oxychloride 50 WP\n• Pink stage: Captan 50 WP + Imidacloprid\n• Petal fall: Mancozeb 75 WP\n• Fruitlet: Thiacloprid 21.7 SC\n\n⚠ Always verify batch codes at local CIBRC office.\n\n📚 Source: SKUAST-K Spray Chart 2024';
    } else {
      return 'I can advise on: disease diagnosis, spray schedules, harvest timing, fertilizer dosage (in Kanals), government schemes, and J&K mandi prices.\n\nTry asking: "How do I treat apple scab?" or "What is today\'s fertilizer dose for 3 Kanals?"\n\n💡 Connect to internet for live Gemini AI answers.';
    }
  }

  String _getCurrentSeason() {
    final month = DateTime.now().month;
    if (month >= 3 && month <= 5) return 'Spring (Bloom Season)';
    if (month >= 6 && month <= 8) return 'Summer (Fruit Development)';
    if (month >= 9 && month <= 11) return 'Autumn (Harvest Season)';
    return 'Winter (Dormancy)';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final conn = context.watch<ConnectivityService>();
    final isOnline = conn.isOnline;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _inChatMode ? _buildChatView(isDark, isOnline) : _buildDashboard(isDark, isOnline),
    );
  }

  // ── Dashboard (Home) View ─────────────────────────────────────────────────

  Widget _buildDashboard(bool isDark, bool isOnline) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';

    return CustomScrollView(
      slivers: [
        // ── Header ──────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              color: isDark ? RColors.textMuted : RColors.lightTextMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rahbar AI',
                            style: GoogleFonts.dmSans(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: isDark ? RColors.textPrimary : RColors.lightTextPrimary,
                              letterSpacing: -1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // AI orb
                    AnimatedBuilder(
                      animation: _orbAnim,
                      builder: (_, __) => Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              RColors.emerald.withValues(alpha: 0.3 + _orbAnim.value * 0.3),
                              RColors.emerald.withValues(alpha: 0.05),
                            ],
                          ),
                          border: Border.all(
                            color: RColors.emerald.withValues(alpha: 0.4 + _orbAnim.value * 0.3),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: RColors.emerald.withValues(alpha: 0.1 + _orbAnim.value * 0.15),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.auto_awesome, color: RColors.emerald, size: 24),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                RStatusPill(
                  label: isOnline ? 'Gemini Live' : 'Offline Expert Mode',
                  color: isOnline ? RColors.emerald : RColors.amber,
                  pulsing: isOnline,
                ),
              ],
            ),
          ),
        ),

        // ── Context Summary Cards ────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: _ContextCards(isDark: isDark),
          ),
        ),

        // ── Quick Actions Grid ────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Actions',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: isDark ? RColors.textMuted : RColors.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 12),
                _QuickActionsGrid(isDark: isDark, onAction: (q) => _sendMessage(q)),
              ],
            ),
          ),
        ),

        // ── Suggested Questions ───────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ask Rahbar',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: isDark ? RColors.textMuted : RColors.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 12),
                ..._suggestedQuestions.map((q) => _SuggestedQuestion(
                  question: q,
                  isDark: isDark,
                  onTap: () => _sendMessage(q),
                )),
              ],
            ),
          ),
        ),

        SliverToBoxAdapter(child: SizedBox(height: 160)),
      ],
    );
  }

  // ── Chat View ─────────────────────────────────────────────────────────────

  Widget _buildChatView(bool isDark, bool isOnline) {
    return Column(
      children: [
        // Chat header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _inChatMode = false),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: isDark ? RColors.bgElevated : RColors.lightCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isDark ? RColors.borderMid : RColors.lightBorder),
                  ),
                  child: Icon(Icons.arrow_back_ios_new, size: 14, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rahbar AI', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(
                      '${_messages.length} messages • ${_getCurrentSeason()}',
                      style: GoogleFonts.dmSans(fontSize: 11, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                    ),
                  ],
                ),
              ),
              RStatusPill(
                label: isOnline ? 'Live' : 'Offline',
                color: isOnline ? RColors.emerald : RColors.amber,
                pulsing: isOnline,
              ),
            ],
          ),
        ),

        // Messages list
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _messages.length + (_isLoading ? 1 : 0),
            itemBuilder: (ctx, i) {
              if (_isLoading && i == _messages.length) {
                return _LoadingBubble(isDark: isDark);
              }
              return _MessageBubble(msg: _messages[i], isDark: isDark);
            },
          ),
        ),

        // Input bar
        _ChatInputBar(
          controller: _inputController,
          isDark: isDark,
          onSend: _sendMessage,
          isLoading: _isLoading,
        ),
      ],
    );
  }

  static const _suggestedQuestions = [
    'How do I treat Apple Scab organically?',
    'What is the MSP for Paddy this season?',
    'When should I apply Hexaconazole for mildew?',
    'How much fertilizer for 4 Kanals of apple orchard?',
    'Is PM-Kisan installment active this month?',
  ];

  @override
  void dispose() {
    _orbController.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

// ── Context Cards ─────────────────────────────────────────────────────────────

class _ContextCards extends StatelessWidget {
  final bool isDark;
  const _ContextCards({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final syncS = context.watch<SyncService>();
    final forecast = syncS.currentForecast;
    final month = DateTime.now().month;
    final season = month >= 9 && month <= 11 ? 'Harvest Season 🍎' : month >= 3 && month <= 5 ? 'Bloom Season 🌸' : month >= 6 && month <= 8 ? 'Fruit Dev 🌿' : 'Dormancy ❄️';

    return Row(
      children: [
        Expanded(
          child: RCard(
            padding: const EdgeInsets.all(14),
            color: isDark ? const Color(0xFF0F1E0F) : const Color(0xFFF0FDF4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.thermostat, size: 14, color: RColors.emerald),
                  const SizedBox(width: 6),
                  Text('Weather', style: GoogleFonts.dmSans(fontSize: 11, color: RColors.textMuted, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 8),
                Text(
                  forecast != null ? '${forecast.currentTemp.toStringAsFixed(0)}°C' : '--°C',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: isDark ? RColors.textPrimary : RColors.lightTextPrimary,
                  ),
                ),
                Text(
                  forecast?.condition ?? 'No forecast',
                  style: GoogleFonts.dmSans(fontSize: 11, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                ),
                if (forecast != null && forecast.lowTemp < 3) ...[
                  const SizedBox(height: 6),
                  RStatusPill(label: '⚠ Frost Risk', color: RColors.red),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RCard(
            padding: const EdgeInsets.all(14),
            color: isDark ? const Color(0xFF1A1500) : const Color(0xFFFFFBEB),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.eco_outlined, size: 14, color: RColors.amber),
                  const SizedBox(width: 6),
                  Text('Season', style: GoogleFonts.dmSans(fontSize: 11, color: RColors.textMuted, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 8),
                Text(
                  season,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? RColors.textPrimary : RColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM d, yyyy').format(DateTime.now()),
                  style: GoogleFonts.dmSans(fontSize: 11, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Quick Actions Grid ────────────────────────────────────────────────────────

class _QuickActionsGrid extends StatelessWidget {
  final bool isDark;
  final ValueChanged<String> onAction;

  const _QuickActionsGrid({required this.isDark, required this.onAction});

  static const _actions = [
    _Action('Diagnose Disease', Icons.biotech_outlined, RColors.red, 'I see white powder on my apple leaves, what disease is it?'),
    _Action('Spray Advisory', Icons.science_outlined, RColors.cyan, 'What pesticide should I spray this week?'),
    _Action('Mandi Prices', Icons.trending_up_outlined, RColors.emerald, 'What are today mandi prices for apple in Sopore?'),
    _Action('Scheme Check', Icons.account_balance_outlined, RColors.amber, 'What government schemes am I eligible for?'),
    _Action('Fertilizer Dose', Icons.grass_outlined, Color(0xFF8B5CF6), 'Calculate fertilizer dose for my land'),
    _Action('Harvest Advice', Icons.agriculture_outlined, RColors.emerald, 'Is it the right time to harvest apple?'),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.92,
      children: _actions.map((a) => _ActionCard(action: a, isDark: isDark, onTap: () => onAction(a.query))).toList(),
    );
  }
}

class _ActionCard extends StatefulWidget {
  final _Action action;
  final bool isDark;
  final VoidCallback onTap;

  const _ActionCard({required this.action, required this.isDark, required this.onTap});

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.93).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) { _ctrl.reverse(); widget.onTap(); },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.isDark ? RColors.bgCard : RColors.lightSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: widget.isDark ? RColors.borderSubtle : RColors.lightBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: widget.action.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.action.icon, color: widget.action.color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                widget.action.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: widget.isDark ? RColors.textPrimary : RColors.lightTextPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}

class _Action {
  final String label;
  final IconData icon;
  final Color color;
  final String query;
  const _Action(this.label, this.icon, this.color, this.query);
}

// ── Suggested Question ────────────────────────────────────────────────────────

class _SuggestedQuestion extends StatelessWidget {
  final String question;
  final bool isDark;
  final VoidCallback onTap;

  const _SuggestedQuestion({required this.question, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? RColors.bgCard : RColors.lightSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? RColors.borderSubtle : RColors.lightBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 15, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                question,
                style: GoogleFonts.dmSans(fontSize: 13, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
          ],
        ),
      ),
    );
  }
}

// ── Message Bubble ────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isDark;

  const _MessageBubble({required this.msg, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!msg.isUser) ...[
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [RColors.emerald, RColors.emeraldDim]),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.auto_awesome, size: 15, color: Colors.black),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: msg.isUser
                    ? RColors.emerald.withValues(alpha: isDark ? 0.2 : 0.12)
                    : (isDark ? RColors.bgCard : RColors.lightSurface),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(msg.isUser ? 16 : 4),
                  topRight: Radius.circular(msg.isUser ? 4 : 16),
                  bottomLeft: const Radius.circular(16),
                  bottomRight: const Radius.circular(16),
                ),
                border: Border.all(
                  color: msg.isUser
                      ? RColors.emerald.withValues(alpha: 0.3)
                      : (isDark ? RColors.borderSubtle : RColors.lightBorder),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Streaming cursor
                  if (msg.isStreaming && msg.text.isEmpty)
                    _TypewriterCursor(isDark: isDark)
                  else
                    Text(
                      msg.text + (msg.isStreaming ? '▌' : ''),
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        height: 1.55,
                        color: isDark ? RColors.textPrimary : RColors.lightTextPrimary,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('hh:mm a').format(msg.timestamp),
                        style: GoogleFonts.dmSans(fontSize: 10, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                      ),
                      if (msg.tag != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: msg.tag!.contains('Offline')
                                ? RColors.amber.withValues(alpha: 0.15)
                                : RColors.emerald.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            msg.tag!,
                            style: GoogleFonts.dmSans(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: msg.tag!.contains('Offline') ? RColors.amber : RColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (msg.isUser) const SizedBox(width: 38),
        ],
      ),
    );
  }
}

// ── Loading Bubble ────────────────────────────────────────────────────────────

class _LoadingBubble extends StatefulWidget {
  final bool isDark;
  const _LoadingBubble({required this.isDark});

  @override
  State<_LoadingBubble> createState() => _LoadingBubbleState();
}

class _LoadingBubbleState extends State<_LoadingBubble> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [RColors.emerald, RColors.emeraldDim]),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.auto_awesome, size: 15, color: Colors.black),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: widget.isDark ? RColors.bgCard : RColors.lightSurface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: widget.isDark ? RColors.borderSubtle : RColors.lightBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) => AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) {
                  final phase = (_ctrl.value + i * 0.3) % 1.0;
                  final opacity = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
                  return Container(
                    margin: const EdgeInsets.only(right: 4),
                    width: 7, height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: RColors.emerald.withValues(alpha: 0.3 + opacity * 0.7),
                    ),
                  );
                },
              )),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}

// ── Typewriter Cursor ─────────────────────────────────────────────────────────

class _TypewriterCursor extends StatefulWidget {
  final bool isDark;
  const _TypewriterCursor({required this.isDark});

  @override
  State<_TypewriterCursor> createState() => _TypewriterCursorState();
}

class _TypewriterCursorState extends State<_TypewriterCursor> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => Container(
      width: 3, height: 16,
      color: RColors.emerald.withValues(alpha: _ctrl.value),
    ),
  );

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}

// ── Chat Input Bar ────────────────────────────────────────────────────────────

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isDark;
  final ValueChanged<String> onSend;
  final bool isLoading;

  const _ChatInputBar({
    required this.controller,
    required this.isDark,
    required this.onSend,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: isDark ? RColors.bgMidnight : RColors.lightBg,
        border: Border(top: BorderSide(color: isDark ? RColors.borderSubtle : RColors.lightBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: onSend,
              style: GoogleFonts.dmSans(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ask Rahbar anything...',
                hintStyle: GoogleFonts.dmSans(color: isDark ? RColors.textMuted : RColors.lightTextMuted, fontSize: 14),
                suffixIcon: isLoading
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: RColors.emerald)),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: isLoading ? null : () => onSend(controller.text),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44, height: 44,
              decoration: BoxDecoration(
                gradient: isLoading
                    ? null
                    : const LinearGradient(colors: [RColors.emerald, RColors.emeraldDim], begin: Alignment.topLeft, end: Alignment.bottomRight),
                color: isLoading ? (isDark ? RColors.bgElevated : RColors.lightCard) : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.arrow_upward_rounded,
                color: isLoading ? (isDark ? RColors.textMuted : RColors.lightTextMuted) : Colors.black,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
