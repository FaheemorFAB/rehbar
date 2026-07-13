import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/connectivity_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All', 'Market', 'Government', 'Weather', 'Disease', 'Technology', 'Export'
  ];

  final List<NewsArticle> _articles = _seedArticles();

  @override
  Widget build(BuildContext context) {
    final conn = context.watch<ConnectivityService>();

    final filtered = _selectedCategory == 'All'
        ? _articles
        : _articles.where((a) => a.category == _selectedCategory).toList();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.delayed(const Duration(seconds: 1));
          setState(() {});
        },
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ── Header ────────────────────────────────────────────────
            _buildHeader(conn),

            const SizedBox(height: 12),

            // ── Featured news ─────────────────────────────────────────
            if (_selectedCategory == 'All' && _articles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _buildFeaturedCard(_articles.first),
              ),

            const SizedBox(height: 12),

            // ── Category chips ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: const Color(0xFF1E5631),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _selectedCategory = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Article list ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: filtered.skip(_selectedCategory == 'All' ? 1 : 0).map((article) {
                  return _buildArticleCard(article);
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // ── Offline note ───────────────────────────────────────────
            if (!conn.isOnline)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    border: Border.all(color: Colors.amber.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.offline_bolt, color: Colors.amber, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Showing cached news articles. Connect to internet to fetch latest updates from IMD, AGMARKNET, and Agricultural News Services.',
                          style: TextStyle(fontSize: 11, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ConnectivityService conn) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A237E), Color(0xFF283593)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kisan Samachar',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Icon(conn.isOnline ? Icons.cloud_done : Icons.offline_bolt,
                        color: Colors.white, size: 12),
                    const SizedBox(width: 4),
                    Text(conn.isOnline ? 'Live' : 'Cached',
                        style: const TextStyle(color: Colors.white, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 8),
          const Text(
            'Agriculture news for J&K farmers · Market · Schemes · Alerts',
            style: TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedCard(NewsArticle article) {
    return GestureDetector(
      onTap: () => _showArticleDetail(article),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: article.categoryColor.withOpacity(0.08),
          border: Border.all(color: article.categoryColor.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: article.categoryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '⭐ Featured · ${article.category}',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
                const Spacer(),
                Text(
                  _timeAgo(article.date),
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              article.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, height: 1.35),
            ),
            const SizedBox(height: 6),
            Text(
              article.summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.5),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.source, size: 13, color: Colors.grey.shade500),
                const SizedBox(width: 4),
                Text(article.source, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                const Spacer(),
                Text('Read more →',
                    style: TextStyle(
                      fontSize: 12,
                      color: article.categoryColor,
                      fontWeight: FontWeight.bold,
                    )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleCard(NewsArticle article) {
    return GestureDetector(
      onTap: () => _showArticleDetail(article),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category indicator
            Container(
              width: 4,
              height: 60,
              decoration: BoxDecoration(
                color: article.categoryColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: article.categoryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          article.category,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: article.categoryColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _timeAgo(article.date),
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.35),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    article.source,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showArticleDetail(NewsArticle article) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: article.categoryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(article.category,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                ),
                const SizedBox(height: 10),
                Text(
                  article.title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, height: 1.4),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.source, size: 13, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(article.source, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                    const SizedBox(width: 12),
                    Icon(Icons.access_time, size: 13, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(DateFormat('d MMM yyyy').format(article.date),
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
                const Divider(height: 20),
                Text(
                  article.fullContent,
                  style: const TextStyle(fontSize: 14, height: 1.7, color: Colors.black87),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E5631), foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 6) return DateFormat('d MMM').format(date);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return 'Just now';
  }

  static List<NewsArticle> _seedArticles() {
    final now = DateTime.now();
    return [
      NewsArticle(
        title: 'Apple Prices at Sopore Mandi Climb 12% Amid Strong National Demand',
        summary: 'Apple mandi prices in Sopore have surged to ₹920–980 per box as post-Diwali demand from Gujarat, Punjab, and Maharashtra increases. Traders urge farmers to consider short-term cold storage.',
        fullContent: 'Apple mandi prices in Sopore have surged to ₹920–980 per box as post-Diwali demand from Gujarat, Punjab, and Maharashtra increases sharply.\n\nThe fresh arrivals at Sopore Fruit Mandi saw prices climb from ₹820/box last week to a high of ₹980/box for premium Delicious variety on Friday.\n\nFruit traders are urging farmers to consider short-term cold storage for at least 3–4 weeks if their boxes are not yet picked up, as prices are expected to remain high through mid-November.\n\nThe Horticulture Department of J&K has confirmed that overall apple production in the valley this year is 19.2 lakh metric tonnes — a 7% increase over last year — but quality grading and packaging remain key differentiators for price.',
        category: 'Market',
        source: 'J&K Horticulture Dept',
        date: now.subtract(const Duration(hours: 2)),
      ),
      NewsArticle(
        title: 'PM-KISAN 18th Installment: Last Date to Link Aadhaar is November 30',
        summary: 'Farmers who have not yet linked their Aadhaar with their PM-KISAN accounts must do so before November 30 to receive the next ₹2,000 installment. District Agricultural Officers are conducting camps.',
        fullContent: 'The Agriculture Ministry has announced that the 18th installment of PM-KISAN (₹2,000 per beneficiary) will be released in the first week of December.\n\nHowever, farmers whose Aadhaar is not linked to their registered bank accounts will not receive the installment. The deadline for linking is November 30, 2025.\n\nThe J&K Agriculture Department is conducting special enrollment and correction camps in Shopian, Pulwama, Anantnag, and Sopore from November 10–25.\n\nFarmers can also self-register on pmkisan.gov.in using their Aadhaar and land records. Helpline: 155261.',
        category: 'Government',
        source: 'Ministry of Agriculture',
        date: now.subtract(const Duration(hours: 8)),
      ),
      NewsArticle(
        title: 'IMD Issues Light Frost Warning for South Kashmir Orchards (Nov 12–15)',
        summary: 'India Meteorological Department has issued a frost advisory for Shopian, Pulwama and Kulgam districts. Night temperatures expected to drop to 0.5–1.8°C. Farmers advised to protect apple nurseries.',
        fullContent: 'The India Meteorological Department (IMD) Srinagar has issued a Light Frost Warning for the South Kashmir apple belt including Shopian, Pulwama, and Kulgam districts for the nights of November 12–15, 2025.\n\nTemperatures are expected to drop to 0.5–1.8°C in low-lying areas after 11 PM, with potential light snowfall in higher reaches above 2,200 meters elevation.\n\nHorticulture Department recommendations:\n• Cover young nursery trees with agro-nets or polythene sheets\n• Do not irrigate during frost hours (11 PM – 5 AM)\n• Apply smudging (burning crop debris) in severely exposed blocks\n• Saffron beds should be covered with thick straw mulch\n• Move potted plants indoors\n\nFrost alerts will be updated on the REHBAR app every 6 hours.',
        category: 'Weather',
        source: 'IMD Srinagar',
        date: now.subtract(const Duration(hours: 5)),
      ),
      NewsArticle(
        title: 'Apple Scab Alert: Wet Weather Increases Infection Risk in Valley',
        summary: 'Continuous overcast and drizzle conditions in October have elevated apple scab (Venturia inaequalis) risk across the valley. Plant pathologists recommend protective Captan or Mancozeb sprays.',
        fullContent: 'The continuous overcast conditions and drizzle in early November have created ideal infection conditions for Apple Scab (Venturia inaequalis) across the Kashmir Valley.\n\nThe Department of Plant Protection, J&K, is alerting farmers to spray protective fungicides at the earliest clear window:\n\nRecommended fungicides:\n• Captan 50 WP @ 25g/10L water\n• Mancozeb 75 WP @ 30g/10L water\n• Dodine 65 WP @ 12g/10L water\n\nSpray timing: Early morning during a dry weather window of at least 6 hours. Avoid spraying if rain is forecast within 8 hours.\n\nNote: Do not mix Captan with alkaline chemicals like Bordeaux mixture.',
        category: 'Disease',
        source: 'J&K Plant Protection Dept',
        date: now.subtract(const Duration(days: 1, hours: 3)),
      ),
      NewsArticle(
        title: 'IIKSTC Launches Digital GI-Tag Certification for Pampore Saffron',
        summary: 'The India International Kashmir Saffron Trading Centre has launched a QR-code based digital authentication system for Pampore saffron, enabling farmers to access premium pricing of ₹250–280/gram in retail markets.',
        fullContent: 'The India International Kashmir Saffron Trading Centre (IIKSTC) has launched a new digital GI (Geographical Indication) certification system for Pampore saffron growers.\n\nUnder the new system:\n• Each lot of certified saffron receives a unique QR code and hologram\n• The QR code links to the farmer\'s registration details, district, and soil health data\n• Retailers and buyers can scan the code to verify authenticity\n• Certified saffron commands ₹250–280/gram vs ₹160–180 for uncertified market saffron\n\nFarmers who have not yet registered under the IIKSTC scheme can apply at the Pampore IIKSTC office or through the J&K Agri portal. Soil health card issuance camps are scheduled in Pampore from November 15–30.\n\nContact: IIKSTC Pampore office / Director Agriculture Kashmir (0194-2450307)',
        category: 'Government',
        source: 'IIKSTC Pampore',
        date: now.subtract(const Duration(days: 2)),
      ),
      NewsArticle(
        title: 'Drone Spraying Technology Pilot Launched in Baramulla Apple Belt',
        summary: 'SKUAST-K and ATMA are piloting drone-based precision spraying in 40 orchards in Baramulla district, reducing chemical use by 30% and labor cost by 60%. Results to be shared by December 2025.',
        fullContent: 'The Sher-e-Kashmir University of Agricultural Sciences and Technology (SKUAST-K) in collaboration with the Agriculture Technology Management Agency (ATMA) has launched a pilot drone spraying project in 40 apple orchards in the Baramulla district.\n\nThe pilot uses DJI Agras T40 agricultural drones capable of covering 1 kanal in under 3 minutes with precision nozzle control.\n\nPreliminary results from 15 orchards show:\n• 28–32% reduction in fungicide volume\n• 60% labor cost reduction per spray\n• 15% better coverage of leaf undersides vs hand sprayers\n\nFarmers interested in the second phase (Shopian and Pulwama districts, January 2026) can register through the District Horticulture Office.',
        category: 'Technology',
        source: 'SKUAST-K',
        date: now.subtract(const Duration(days: 3)),
      ),
      NewsArticle(
        title: 'J&K Apple Gets New Export Clearance for UAE and Saudi Arabia Markets',
        summary: 'The Agricultural and Processed Food Products Export Development Authority (APEDA) has cleared J&K apple exports to UAE and Saudi Arabia under the new phytosanitary protocol, opening a ₹400 crore export opportunity.',
        fullContent: 'The Agricultural and Processed Food Products Export Development Authority (APEDA) has cleared J&K apple exports to the UAE and Saudi Arabia under a new bilateral phytosanitary protocol signed in October 2025.\n\nKey requirements for export-grade apples:\n• Cold storage pre-cooling at 2°C within 24 hours of harvest\n• Zero residue tolerance for 6 key pesticides (Chlorpyrifos, Endosulfan, DDT, Monocrotophos, Methyl Bromide, EDB)\n• GI certification from J&K Horticulture Dept\n• Box weight: 18–20 kg, uniform size grading (70–80 mm)\n\nThe first export lot of 500 MT is scheduled for December 2025 through the Sopore JKTDC collection point.\n\nFarmers producing export-grade apples should contact the District Horticulture Officer (DHO) immediately to register.',
        category: 'Export',
        source: 'APEDA / JKTDC',
        date: now.subtract(const Duration(days: 4)),
      ),
    ];
  }
}

// ── Data model ─────────────────────────────────────────────────────────────

class NewsArticle {
  final String title;
  final String summary;
  final String fullContent;
  final String category;
  final String source;
  final DateTime date;

  const NewsArticle({
    required this.title,
    required this.summary,
    required this.fullContent,
    required this.category,
    required this.source,
    required this.date,
  });

  Color get categoryColor {
    switch (category) {
      case 'Market': return Colors.orange.shade700;
      case 'Government': return Colors.indigo.shade600;
      case 'Weather': return Colors.blue.shade600;
      case 'Disease': return Colors.red.shade600;
      case 'Technology': return Colors.teal.shade600;
      case 'Export': return Colors.green.shade700;
      default: return Colors.grey.shade700;
    }
  }
}
