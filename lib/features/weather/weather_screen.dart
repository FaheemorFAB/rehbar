import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../services/sync_service.dart';
import '../../services/connectivity_service.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> with TickerProviderStateMixin {
  late AnimationController _bgCtrl;
  late Animation<double> _bgAnim;

  // Mock hourly forecast
  final List<_HourForecast> _hourly = [
    _HourForecast(time: 'Now', icon: Icons.wb_cloudy_outlined, temp: 14, rain: 0),
    _HourForecast(time: '3PM', icon: Icons.wb_sunny_outlined, temp: 17, rain: 0),
    _HourForecast(time: '6PM', icon: Icons.wb_cloudy_outlined, temp: 15, rain: 10),
    _HourForecast(time: '9PM', icon: Icons.nights_stay_outlined, temp: 11, rain: 20),
    _HourForecast(time: '12AM', icon: Icons.nights_stay_outlined, temp: 8, rain: 35),
    _HourForecast(time: '3AM', icon: Icons.ac_unit, temp: 5, rain: 50),
    _HourForecast(time: '6AM', icon: Icons.wb_twilight, temp: 6, rain: 40),
  ];

  final List<_DayForecast> _daily = [
    _DayForecast(day: 'Today', icon: Icons.wb_cloudy_outlined, high: 21, low: 5, condition: 'Partly Cloudy', rainChance: 10),
    _DayForecast(day: 'Tue', icon: Icons.thunderstorm_outlined, high: 18, low: 8, condition: 'Rain', rainChance: 75),
    _DayForecast(day: 'Wed', icon: Icons.wb_sunny_outlined, high: 23, low: 4, condition: 'Clear', rainChance: 5),
    _DayForecast(day: 'Thu', icon: Icons.wb_cloudy_outlined, high: 20, low: 6, condition: 'Overcast', rainChance: 20),
    _DayForecast(day: 'Fri', icon: Icons.wb_sunny_outlined, high: 25, low: 7, condition: 'Sunny', rainChance: 0),
  ];

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat(reverse: true);
    _bgAnim = CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut);
  }

  String _getAIAdvisory(WeatherForecast? forecast) {
    if (forecast == null) return 'Connect to get AI weather advisory';
    if (forecast.lowTemp < 2.0) return '🚨 CRITICAL: Frost tonight — do NOT spray. Cover saffron beds immediately. Apply anti-frost irrigation.';
    if (_daily[1].rainChance > 60) return '🌧 Rain tomorrow (${_daily[1].rainChance}%) — Delay all spray operations. Good time to apply fertilizer when rain stops.';
    if (forecast.currentTemp > 28) return '☀️ High heat stress — water orchards early morning. Consider shade netting for young plants.';
    return '✅ Favorable conditions — Ideal window for pesticide application today before 10AM.';
  }

  Color _getTempColor(double temp) {
    if (temp < 2) return RColors.cyan;
    if (temp < 10) return const Color(0xFF60A5FA);
    if (temp < 20) return RColors.emerald;
    if (temp < 28) return RColors.amber;
    return RColors.red;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sync = context.watch<SyncService>();
    final conn = context.watch<ConnectivityService>();
    final forecast = sync.currentForecast;
    final temp = forecast?.currentTemp ?? 14.0;
    final condition = forecast?.condition ?? 'Partly Cloudy';
    final low = forecast?.lowTemp ?? 4.0;
    final high = forecast?.highTemp ?? 21.0;
    final tempColor = _getTempColor(temp);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ──────────────────────────────────────────────
          SliverToBoxAdapter(
            child: AnimatedBuilder(
              animation: _bgAnim,
              builder: (_, __) => Container(
                margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            tempColor.withValues(alpha: 0.15 + _bgAnim.value * 0.08),
                            RColors.bgCard,
                          ]
                        : [
                            tempColor.withValues(alpha: 0.08 + _bgAnim.value * 0.05),
                            RColors.lightSurface,
                          ],
                  ),
                  border: Border.all(
                    color: tempColor.withValues(alpha: 0.25 + _bgAnim.value * 0.15),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tempColor.withValues(alpha: 0.08 + _bgAnim.value * 0.06),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.location_on, size: 13, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                                const SizedBox(width: 4),
                                Text(
                                  'Shopian, J&K',
                                  style: GoogleFonts.dmSans(fontSize: 13, color: isDark ? RColors.textMuted : RColors.lightTextMuted, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${temp.toStringAsFixed(0)}',
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 72,
                                    fontWeight: FontWeight.w700,
                                    color: tempColor,
                                    height: 1,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    '°C',
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w400,
                                      color: tempColor.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              condition,
                              style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w600, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'H:${high.toStringAsFixed(0)}°  L:${low.toStringAsFixed(0)}°  •  ${DateFormat('EEE, MMM d').format(DateTime.now())}',
                              style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                            ),
                          ],
                        ),
                        const Spacer(),
                        _BigWeatherIcon(condition: condition, color: tempColor, bgAnim: _bgAnim),
                      ],
                    ),
                    if (low < 3) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: RColors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: RColors.red.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.ac_unit, color: RColors.red, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'FROST WARNING: Low ${low.toStringAsFixed(1)}°C tonight',
                                style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: RColors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // ── Connectivity + Sync Status ────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  RStatusPill(
                    label: conn.isOnline ? 'Live Data' : 'Cached Forecast',
                    color: conn.isOnline ? RColors.emerald : RColors.amber,
                    pulsing: conn.isOnline,
                  ),
                  const SizedBox(width: 8),
                  if (forecast != null)
                    Text(
                      'Updated ${DateFormat('hh:mm a').format(forecast.timestamp)}',
                      style: GoogleFonts.dmSans(fontSize: 11, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
                    ),
                ],
              ),
            ),
          ),

          // ── Hourly Forecast ───────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 0, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: _SectionLabel(title: 'Hourly', isDark: isDark),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 95,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _hourly.length,
                      itemBuilder: (ctx, i) => _HourlyCard(item: _hourly[i], isDark: isDark, index: i),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 5-Day Forecast ────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(title: '5-Day Forecast', isDark: isDark),
                  const SizedBox(height: 12),
                  RCard(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      children: List.generate(_daily.length, (i) => Column(
                        children: [
                          _DayForecastRow(item: _daily[i], isDark: isDark),
                          if (i < _daily.length - 1) Divider(height: 1, color: isDark ? RColors.borderSubtle : RColors.lightBorder, indent: 16, endIndent: 16),
                        ],
                      )),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── AI Advisory ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(title: 'AI Farm Advisory', isDark: isDark),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F1E0F) : const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: RColors.emerald.withValues(alpha: 0.25), width: 1),
                      boxShadow: [
                        BoxShadow(color: RColors.emerald.withValues(alpha: 0.06), blurRadius: 16),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                              Text('Rahbar Advises', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: RColors.emerald, letterSpacing: 0.5)),
                              const SizedBox(height: 6),
                              Text(
                                _getAIAdvisory(forecast),
                                style: GoogleFonts.dmSans(fontSize: 14, height: 1.5, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Farm Weather Metrics ──────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(title: 'Farm Metrics', isDark: isDark),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.7,
                    children: [
                      _MetricCard(icon: Icons.water_drop_outlined, label: 'Humidity', value: '68%', color: RColors.cyan, isDark: isDark),
                      _MetricCard(icon: Icons.air, label: 'Wind', value: '12 km/h', color: RColors.emerald, isDark: isDark),
                      _MetricCard(icon: Icons.visibility_outlined, label: 'Visibility', value: '10 km', color: RColors.amber, isDark: isDark),
                      _MetricCard(icon: Icons.compress, label: 'Pressure', value: '1013 hPa', color: const Color(0xFF8B5CF6), isDark: isDark),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 160)),
        ],
      ),
    );
  }

  @override
  void dispose() { _bgCtrl.dispose(); super.dispose(); }
}

// ── Big Weather Icon ──────────────────────────────────────────────────────────

class _BigWeatherIcon extends StatelessWidget {
  final String condition;
  final Color color;
  final Animation<double> bgAnim;

  const _BigWeatherIcon({required this.condition, required this.color, required this.bgAnim});

  IconData _getIcon() {
    final c = condition.toLowerCase();
    if (c.contains('sun') || c.contains('clear')) return Icons.wb_sunny;
    if (c.contains('rain') || c.contains('shower')) return Icons.umbrella;
    if (c.contains('thunder')) return Icons.flash_on;
    if (c.contains('snow') || c.contains('frost') || c.contains('freez')) return Icons.ac_unit;
    if (c.contains('fog') || c.contains('mist')) return Icons.foggy;
    return Icons.wb_cloudy;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: bgAnim,
      builder: (_, __) => Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.08 + bgAnim.value * 0.06),
        ),
        child: Icon(_getIcon(), color: color, size: 48),
      ),
    );
  }
}

// ── Section Label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String title;
  final bool isDark;
  const _SectionLabel({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: GoogleFonts.dmSans(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.0,
      color: isDark ? RColors.textMuted : RColors.lightTextMuted,
    ),
  );
}

// ── Hourly Card ───────────────────────────────────────────────────────────────

class _HourlyCard extends StatelessWidget {
  final _HourForecast item;
  final bool isDark;
  final int index;

  const _HourlyCard({required this.item, required this.isDark, required this.index});

  @override
  Widget build(BuildContext context) {
    final isNow = index == 0;
    return Container(
      width: 68,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isNow
            ? RColors.emerald.withValues(alpha: 0.18)
            : (isDark ? RColors.bgCard : RColors.lightSurface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNow ? RColors.emerald.withValues(alpha: 0.4) : (isDark ? RColors.borderSubtle : RColors.lightBorder),
          width: isNow ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            item.time,
            style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w600, color: isNow ? RColors.emerald : (isDark ? RColors.textMuted : RColors.lightTextMuted)),
          ),
          const SizedBox(height: 6),
          Icon(item.icon, size: 22, color: isNow ? RColors.emerald : (isDark ? RColors.textMuted : RColors.lightTextMuted)),
          const SizedBox(height: 6),
          Text(
            '${item.temp}°',
            style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w700, color: isDark ? RColors.textPrimary : RColors.lightTextPrimary),
          ),
          if (item.rain > 0)
            Text(
              '${item.rain}%',
              style: GoogleFonts.dmSans(fontSize: 9, color: RColors.cyan, fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}

// ── Day Forecast Row ──────────────────────────────────────────────────────────

class _DayForecastRow extends StatelessWidget {
  final _DayForecast item;
  final bool isDark;

  const _DayForecastRow({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text(item.day, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 13))),
          const SizedBox(width: 12),
          Icon(item.icon, size: 20, color: isDark ? RColors.textMuted : RColors.lightTextMuted),
          const SizedBox(width: 8),
          Expanded(child: Text(item.condition, style: GoogleFonts.dmSans(fontSize: 12, color: isDark ? RColors.textMuted : RColors.lightTextMuted))),
          if (item.rainChance > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text('${item.rainChance}%', style: GoogleFonts.dmSans(fontSize: 11, color: RColors.cyan, fontWeight: FontWeight.w600)),
            ),
          Text('${item.high}°', style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w700, fontSize: 13)),
          Text('  ${item.low}°', style: GoogleFonts.jetBrainsMono(fontSize: 13, color: isDark ? RColors.textMuted : RColors.lightTextMuted)),
        ],
      ),
    );
  }
}

// ── Metric Card ───────────────────────────────────────────────────────────────

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;

  const _MetricCard({required this.icon, required this.label, required this.value, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) => RCard(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: GoogleFonts.dmSans(fontSize: 10, color: isDark ? RColors.textMuted : RColors.lightTextMuted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(value, style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    ),
  );
}

// ── Data Models ───────────────────────────────────────────────────────────────

class _HourForecast {
  final String time;
  final IconData icon;
  final int temp;
  final int rain;
  const _HourForecast({required this.time, required this.icon, required this.temp, required this.rain});
}

class _DayForecast {
  final String day;
  final IconData icon;
  final int high;
  final int low;
  final String condition;
  final int rainChance;
  const _DayForecast({required this.day, required this.icon, required this.high, required this.low, required this.condition, required this.rainChance});
}
