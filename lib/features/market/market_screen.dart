import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../services/connectivity_service.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  String _selectedDistrict = 'Sopore';
  final List<String> _districts = ['Sopore', 'Narwal', 'Pampore', 'Srinagar', 'Shopian'];
  late ScrollController _tickerCtrl;
  bool _showAllPrices = false;
  Timer? _tickerTimer;

  final List<_CropPrice> _prices = [
    _CropPrice(name: 'Apple A-Grade', unit: '/kg', price: 82, change: 8, trend: [68, 71, 74, 70, 78, 82, 82], sellAdvice: 'HOLD', adviceReason: 'Price rising — wait 3 days', color: RColors.red),
    _CropPrice(name: 'Saffron (Mogra)', unit: '/g', price: 300, change: -5, trend: [320, 315, 308, 295, 300, 298, 300], sellAdvice: 'SELL', adviceReason: 'Peak season, sell before Dec', color: Color(0xFF8B5CF6)),
    _CropPrice(name: 'Walnut (In-shell)', unit: '/kg', price: 128, change: 3, trend: [118, 122, 125, 120, 126, 127, 128], sellAdvice: 'HOLD', adviceReason: 'Market improving week-on-week', color: RColors.amber),
    _CropPrice(name: 'Paddy (MSP)', unit: '/quintal', price: 2183, change: 0, trend: [2183, 2183, 2183, 2183, 2183, 2183, 2183], sellAdvice: 'SELL', adviceReason: 'MSP guaranteed — sell now', color: RColors.emerald),
    _CropPrice(name: 'Cherry', unit: '/kg', price: 180, change: 12, trend: [140, 155, 162, 170, 172, 178, 180], sellAdvice: 'SELL', adviceReason: 'Peak season — sell immediately', color: RColors.red),
    _CropPrice(name: 'Tomato', unit: '/kg', price: 38, change: -15, trend: [52, 50, 48, 42, 39, 38, 38], sellAdvice: 'HOLD', adviceReason: 'Market depressed — cold storage recommended', color: RColors.amber),
  ];

  @override
  void initState() {
    super.initState();
    _tickerCtrl = ScrollController();
    _startTicker();
  }

  void _startTicker() {
    _tickerTimer = Timer(const Duration(seconds: 2), _runTickerLoop);
  }

  void _runTickerLoop() async {
    if (!mounted) return;
    if (_tickerCtrl.hasClients && _tickerCtrl.position.maxScrollExtent > 0) {
      await _tickerCtrl.animateTo(
        _tickerCtrl.position.maxScrollExtent,
        duration: const Duration(seconds: 8),
        curve: Curves.linear,
      );
      if (mounted) {
        _tickerCtrl.jumpTo(0);
      }
    }
    if (mounted) {
      _tickerTimer = Timer(const Duration(seconds: 1), _runTickerLoop);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final conn = context.watch<ConnectivityService>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        slivers: [
          // ── Header ───────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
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
                              'Mandi Prices',
                              style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('EEE, MMM d • hh:mm a').format(DateTime.now()),
                              style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                            ),
                          ],
                        ),
                      ),
                      RStatusPill(
                        label: conn.isOnline ? 'Live' : 'Cached',
                        color: conn.isOnline ? RColors.emerald : RColors.amber,
                        pulsing: conn.isOnline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // District selector
                  SizedBox(
                    height: 36,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _districts.length,
                      itemBuilder: (_, i) {
                        final d = _districts[i];
                        final isSelected = d == _selectedDistrict;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedDistrict = d),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? RColors.emerald : (isDark ? RColors.bgCard : RColors.lightSurface),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isSelected ? RColors.emerald : (isDark ? RColors.borderMid : RColors.lightBorder),
                              ),
                            ),
                            child: Text(
                              d,
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.black : (isDark ? RColors.textMuted : RColors.lightTextMuted),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Live ticker ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? RColors.bgCard : RColors.lightSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? RColors.borderMid : RColors.lightBorder),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: RColors.emerald,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('LIVE', style: GoogleFonts.dmSans(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.black, letterSpacing: 0.5)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _tickerCtrl,
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        _prices.map((p) => '${p.name} ₹${p.price}${p.unit}  ${p.change >= 0 ? '▲' : '▼'}${p.change.abs()}%').join('    •    '),
                        style: GoogleFonts.jetBrainsMono(fontSize: 12, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── AI Sell Advice Banner ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F1E0F) : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RColors.emerald.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [RColors.emerald, RColors.emeraldDim]),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.auto_awesome, color: Colors.black, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI Market Advice', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w700, color: RColors.emerald, letterSpacing: 0.5)),
                          const SizedBox(height: 4),
                          Text(
                            '🍎 Apple prices rising — HOLD for 3 more days. Sopore mandi expecting higher rates after weekend.',
                            style: GoogleFonts.dmSans(fontSize: 13, height: 1.4, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Price Cards ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  Text(
                    'All Crops',
                    style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _showAllPrices = !_showAllPrices),
                    child: Text(
                      _showAllPrices ? 'Show Less' : 'Show All',
                      style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: RColors.emerald),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) => Padding(
                padding: EdgeInsets.fromLTRB(20, i == 0 ? 12 : 10, 20, 0),
                child: _PriceCard(crop: _prices[i], isDark: isDark),
              ),
              childCount: _showAllPrices ? _prices.length : (_prices.length > 3 ? 3 : _prices.length),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 160)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    _tickerCtrl.dispose();
    super.dispose();
  }
}

// ── Price Card ────────────────────────────────────────────────────────────────

class _PriceCard extends StatelessWidget {
  final _CropPrice crop;
  final bool isDark;

  const _PriceCard({required this.crop, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isUp = crop.change >= 0;
    final changeColor = isUp ? RColors.emerald : RColors.red;
    final isSell = crop.sellAdvice == 'SELL';
    final adviceColor = isSell ? RColors.emerald : RColors.amber;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? RColors.bgCard : RColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? RColors.borderSubtle : RColors.lightBorder),
      ),
      child: Row(
        children: [
          // Crop icon
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: crop.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                crop.name.characters.first,
                style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w800, color: crop.color),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Name + advice
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(crop.name, style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: adviceColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        crop.sellAdvice,
                        style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w800, color: adviceColor, letterSpacing: 0.5),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        crop.adviceReason,
                        style: GoogleFonts.dmSans(fontSize: 10, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Price + change + sparkline
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${crop.price}',
                style: GoogleFonts.jetBrainsMono(fontSize: 18, fontWeight: FontWeight.w700, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
              ),
              Row(
                children: [
                  Icon(isUp ? Icons.arrow_upward : Icons.arrow_downward, size: 10, color: changeColor),
                  Text(
                    '${crop.change.abs()}%',
                    style: GoogleFonts.dmSans(fontSize: 11, color: changeColor, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _Sparkline(data: crop.trend, color: changeColor),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Sparkline ─────────────────────────────────────────────────────────────────

class _Sparkline extends StatelessWidget {
  final List<int> data;
  final Color color;
  const _Sparkline({required this.data, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(50, 20),
      painter: _SparklinePainter(data: data, color: color),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<int> data;
  final Color color;
  _SparklinePainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final min = data.reduce((a, b) => a < b ? a : b).toDouble();
    final max = data.reduce((a, b) => a > b ? a : b).toDouble();
    final range = max - min == 0 ? 1.0 : max - min;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = i / (data.length - 1) * size.width;
      final y = (1 - (data[i] - min) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Data Models ───────────────────────────────────────────────────────────────

class _CropPrice {
  final String name;
  final String unit;
  final int price;
  final int change;
  final List<int> trend;
  final String sellAdvice;
  final String adviceReason;
  final Color color;

  const _CropPrice({
    required this.name,
    required this.unit,
    required this.price,
    required this.change,
    required this.trend,
    required this.sellAdvice,
    required this.adviceReason,
    required this.color,
  });
}
