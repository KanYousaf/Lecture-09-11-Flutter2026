import 'package:flutter/material.dart';

import '../services/forex_api_service.dart';

class ForexSentimentScreen extends StatefulWidget {
  const ForexSentimentScreen({super.key});

  @override
  State<ForexSentimentScreen> createState() => _ForexSentimentScreenState();
}

class _ForexSentimentScreenState extends State<ForexSentimentScreen>
    with SingleTickerProviderStateMixin {
  late TabController tabController;

  final ForexApiService forexService = ForexApiService();

  final Color background = const Color(0xFF212121);
  final Color card = const Color(0xFF303030);
  final Color green = const Color(0xFF10A37F);
  final Color red = const Color(0xFFFF6B6B);

  dynamic traderData;
  dynamic technicalData;

  bool traderLoading = true;
  bool technicalLoading = true;

  String? traderError;
  String? technicalError;

  @override
  void initState() {
    super.initState();

    tabController = TabController(length: 2, vsync: this);

    loadTrader();
    loadTechnical();
  }

  // Fetch trader sentiment
  Future<void> loadTrader() async {
    setState(() {
      traderLoading = true;
      traderError = null;
    });

    try {
      final result = await forexService.getTraderSentiment();

      if (!mounted) return;

      setState(() {
        traderData = result;
        traderLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        traderError = e.toString();
        traderLoading = false;
      });
    }
  }

  // Fetch technical sentiment
  Future<void> loadTechnical() async {
    setState(() {
      technicalLoading = true;
      technicalError = null;
    });

    try {
      final result = await forexService.getTechnicalSentiment();

      if (!mounted) return;

      setState(() {
        technicalData = result;
        technicalLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        technicalError = e.toString();
        technicalLoading = false;
      });
    }
  }

  // Extract a single Map from the trader API response
  Map<String, dynamic>? getResponseMap(dynamic response) {
    if (response is! Map) return null;

    dynamic result = response;

    if (response['data'] is Map) {
      result = response['data'];
    }

    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }

    return null;
  }

  // Extract a List of Maps from the technical API response
  List<Map<String, dynamic>> getResponseList(dynamic response) {
    dynamic result = response;

    if (response is Map && response['data'] != null) {
      result = response['data'];
    }

    if (result is List) {
      return result
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    // Also support a single technical response object
    if (result is Map && result.containsKey('symbol')) {
      return [Map<String, dynamic>.from(result)];
    }

    return [];
  }

  // Individual metric card
  Widget metricCard(String title, dynamic value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 10),
          Text(
            value?.toString() ?? 'N/A',
            style: TextStyle(
              color: color ?? Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Responsive metric grid
  Widget metricGrid(List<Widget> items) {
    final width = MediaQuery.of(context).size.width;

    return GridView.count(
      crossAxisCount: width > 600 ? 3 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: items,
    );
  }

  // Trader sentiment display
  Widget traderGrid(dynamic data) {
    final pairs = getResponseList(data);

    if (pairs.isEmpty) {
      return const Center(
        child: Text(
          'No trader sentiment data available.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final width = MediaQuery.of(context).size.width;
    final columns = width > 900
        ? 3
        : width > 600
        ? 2
        : 1;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pairs.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 400,
      ),
      itemBuilder: (context, index) {
        final item = pairs[index];

        final symbol = item['symbol']?.toString() ?? 'N/A';

        final longTrades = item['longTrades'] is Map
            ? item['longTrades'] as Map
            : {};

        final shortTrades = item['shortTrades'] is Map
            ? item['shortTrades'] as Map
            : {};

        final totalTrades = item['totalTrades'] is Map
            ? item['totalTrades'] as Map
            : {};

        Widget tradeRow(String title, dynamic value) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
                Text(
                  value?.toString() ?? 'N/A',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                symbol,
                style: TextStyle(
                  color: green,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Divider(color: Colors.white24),

              const Text(
                'LONG TRADES',
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),

              tradeRow('Percentage', '${longTrades['percentage'] ?? 'N/A'}%'),
              tradeRow('Positions', longTrades['positions']),
              tradeRow('Volume (Lots)', longTrades['volumeLots']),

              const Divider(color: Colors.white24),

              const Text(
                'SHORT TRADES',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),

              tradeRow('Percentage', '${shortTrades['percentage'] ?? 'N/A'}%'),
              tradeRow('Positions', shortTrades['positions']),
              tradeRow('Volume (Lots)', shortTrades['volumeLots']),

              const Divider(color: Colors.white24),

              const Text(
                'TOTAL TRADES',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),

              tradeRow('Positions', totalTrades['positions']),
              tradeRow('Volume (Lots)', totalTrades['volumeLots']),
            ],
          ),
        );
      },
    );
  }

  // Technical sentiment card
  Widget technicalCard(Map<String, dynamic> item) {
    final symbol = item['symbol']?.toString() ?? 'N/A';
    final price = item['lastTradePrice']?.toString() ?? 'N/A';
    final opinion = item['todaysOpinion']?.toString() ?? 'N/A';
    final percentage = item['todaysOpinionPercentage']?.toString() ?? 'N/A';

    final isBuy = opinion.toLowerCase() == 'buy';
    final sentimentColor = isBuy ? green : red;

    final percentageValue = (double.tryParse(percentage) ?? 0).clamp(
      0.0,
      100.0,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  symbol,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: sentimentColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  opinion,
                  style: TextStyle(
                    color: sentimentColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'Last Trade Price',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),

          const SizedBox(height: 5),

          Text(
            price,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sentiment',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              Text(
                '$percentage%',
                style: TextStyle(
                  color: sentimentColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentageValue / 100,
              minHeight: 7,
              color: sentimentColor,
              backgroundColor: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  // Technical sentiment responsive grid
  Widget technicalGrid(dynamic response) {
    final pairs = getResponseList(response);

    if (pairs.isEmpty) {
      return const Center(
        child: Text(
          'No technical sentiment data available.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final width = MediaQuery.of(context).size.width;
    final columns = width > 900
        ? 3
        : width > 600
        ? 2
        : 1;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pairs.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 190,
      ),
      itemBuilder: (context, index) {
        return technicalCard(pairs[index]);
      },
    );
  }

  // Reusable screen section
  Widget responseSection({
    required String title,
    required dynamic data,
    required bool loading,
    required String? error,
    required Future<void> Function() refresh,
    required Widget Function(dynamic) content,
  }) {
    return RefreshIndicator(
      color: green,
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Forex market sentiment data retrieved through RapidAPI.',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.cloud_download, color: green, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RapidAPI Integration',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'HTTP GET Request using Dio',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.check_circle, color: green),
              ],
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: loading ? null : refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Data'),
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(14),
              ),
            ),
          ),

          const SizedBox(height: 20),

          if (loading)
            Center(child: CircularProgressIndicator(color: green))
          else if (error != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 35,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Unable to retrieve data',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(error, style: const TextStyle(color: Colors.grey)),
                  TextButton(
                    onPressed: refresh,
                    child: Text('Try Again', style: TextStyle(color: green)),
                  ),
                ],
              ),
            )
          else if (data != null) ...[
            const Text(
              'Market Overview',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            content(data),
          ] else
            const Text(
              'No response data available.',
              style: TextStyle(color: Colors.grey),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        title: const Text('Forex Market Sentiment'),
        bottom: TabBar(
          controller: tabController,
          indicatorColor: green,
          labelColor: green,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Trader'),
            Tab(icon: Icon(Icons.analytics), text: 'Technical'),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabController,
        children: [
          responseSection(
            title: 'Trader Sentiment',
            data: traderData,
            loading: traderLoading,
            error: traderError,
            refresh: loadTrader,
            content: traderGrid,
          ),
          responseSection(
            title: 'Technical Sentiment',
            data: technicalData,
            loading: technicalLoading,
            error: technicalError,
            refresh: loadTechnical,
            content: technicalGrid,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    tabController.dispose();
    forexService.dispose();
    super.dispose();
  }
}
