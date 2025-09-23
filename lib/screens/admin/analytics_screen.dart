import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Advanced analytics screen for admin dashboard
/// Features: detailed charts, performance metrics, trend analysis
class AnalyticsScreen extends StatefulWidget {
  final Map<String, int> reportStats;
  final Map<String, int> categoryStats;
  final Map<String, dynamic> performanceMetrics;
  final String timePeriod;

  const AnalyticsScreen({
    super.key,
    required this.reportStats,
    required this.categoryStats,
    required this.performanceMetrics,
    required this.timePeriod,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab bar for different analytics views
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.indigo,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.indigo,
            tabs: const [
              Tab(text: 'Overview', icon: Icon(Icons.dashboard_outlined)),
              Tab(text: 'Trends', icon: Icon(Icons.trending_up)),
              Tab(text: 'Performance', icon: Icon(Icons.speed)),
            ],
          ),
        ),

        // Tab view content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(),
              _buildTrendsTab(),
              _buildPerformanceTab(),
            ],
          ),
        ),
      ],
    );
  }

  /// Build overview analytics tab
  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Key metrics cards
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Total Reports',
                  widget.performanceMetrics['totalReports']?.toString() ?? '0',
                  Icons.assignment,
                  Colors.blue,
                  'All time',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricCard(
                  'Completion Rate',
                  '${widget.performanceMetrics['completionRate'] ?? 0}%',
                  Icons.check_circle,
                  Colors.green,
                  'This ${widget.timePeriod}',
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Pending',
                  widget.performanceMetrics['pendingReports']?.toString() ??
                      '0',
                  Icons.pending,
                  Colors.orange,
                  'Needs attention',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricCard(
                  'Avg Resolution',
                  '${widget.performanceMetrics['avgResolutionHours'] ?? 0}h',
                  Icons.timer,
                  Colors.purple,
                  'Average time',
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Charts row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status distribution pie chart
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status Distribution',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 250,
                          child: widget.reportStats.isEmpty
                              ? const Center(child: Text('No data available'))
                              : PieChart(_buildStatusPieChartData()),
                        ),
                        const SizedBox(height: 16),
                        _buildPieChartLegend(),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Category breakdown
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Top Categories',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 250,
                          child: widget.categoryStats.isEmpty
                              ? const Center(child: Text('No data available'))
                              : BarChart(_buildCategoryBarChartData()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Priority analysis
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Priority Analysis',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildPriorityBreakdown(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build trends analytics tab
  Widget _buildTrendsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time series chart
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Report Trends - ${widget.timePeriod.toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 300,
                    child: LineChart(_buildTrendsLineChartData()),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Category trends
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Category Trends',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildCategoryTrendsList(),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Resolution time trends
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resolution Time Analysis',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: BarChart(_buildResolutionTimeChartData()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build performance analytics tab
  Widget _buildPerformanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // SLA compliance
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SLA Compliance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSLACompliance(),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Department performance
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Department Performance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDepartmentPerformance(),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Quality metrics
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quality Metrics',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildQualityMetrics(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build metric card widget
  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build status pie chart data
  PieChartData _buildStatusPieChartData() {
    final sections = widget.reportStats.entries.map((entry) {
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}',
        color: _getStatusColor(entry.key),
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return PieChartData(
      sections: sections,
      centerSpaceRadius: 40,
      sectionsSpace: 2,
    );
  }

  /// Build pie chart legend
  Widget _buildPieChartLegend() {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: widget.reportStats.entries.map((entry) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: _getStatusColor(entry.key),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${entry.key.split('_').map((word) => word[0].toUpperCase() + word.substring(1)).join(' ')} (${entry.value})',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        );
      }).toList(),
    );
  }

  /// Build category bar chart data
  BarChartData _buildCategoryBarChartData() {
    final sortedCategories = widget.categoryStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxValue =
        sortedCategories.isNotEmpty ? sortedCategories.first.value : 1;

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxValue.toDouble() * 1.2,
      barTouchData: BarTouchData(enabled: true),
      titlesData: FlTitlesData(
        show: true,
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (double value, TitleMeta meta) {
              final index = value.toInt();
              if (index < sortedCategories.length) {
                final category = sortedCategories[index].key;
                return Transform.rotate(
                  angle: -0.5,
                  child: Text(
                    category.split(' ').first,
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              }
              return const Text('');
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
          ),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      barGroups: sortedCategories.take(8).toList().asMap().entries.map((entry) {
        return BarChartGroupData(
          x: entry.key,
          barRods: [
            BarChartRodData(
              toY: entry.value.value.toDouble(),
              color: Colors.blue[400],
              width: 20,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        );
      }).toList(),
    );
  }

  /// Build trends line chart data
  LineChartData _buildTrendsLineChartData() {
    // Mock data for trends - in real app, this would come from database
    final spots = List.generate(7, (index) {
      return FlSpot(index.toDouble(), (index * 2 + 5).toDouble());
    });

    return LineChartData(
      gridData: const FlGridData(show: true),
      titlesData: FlTitlesData(
        show: true,
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (double value, TitleMeta meta) {
              final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
              final index = value.toInt();
              if (index >= 0 && index < days.length) {
                return Text(days[index], style: const TextStyle(fontSize: 12));
              }
              return const Text('');
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
          ),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: true),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: Colors.blue,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: Colors.blue.withAlpha(51), // ~20% opacity
          ),
        ),
      ],
    );
  }

  /// Build priority breakdown
  Widget _buildPriorityBreakdown() {
    // Mock priority data
    final priorities = {
      'Critical': 5,
      'High': 15,
      'Medium': 45,
      'Low': 35,
    };

    return Column(
      children: priorities.entries.map((entry) {
        final color = _getPriorityColor(entry.key);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Expanded(
                flex: 3,
                child: LinearProgressIndicator(
                  value: entry.value / 100,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${entry.value}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// Build category trends list
  Widget _buildCategoryTrendsList() {
    return Column(
      children: widget.categoryStats.entries.take(5).map((entry) {
        // Mock trend data
        final trend =
            [1, -1, 1][entry.key.hashCode % 3]; // 1 = up, -1 = down, 0 = same
        final trendPercent = (5 + (entry.key.hashCode % 15)).toString();

        return ListTile(
          leading: Icon(
            trend > 0
                ? Icons.trending_up
                : trend < 0
                    ? Icons.trending_down
                    : Icons.trending_flat,
            color: trend > 0
                ? Colors.green
                : trend < 0
                    ? Colors.red
                    : Colors.grey,
          ),
          title: Text(entry.key),
          subtitle: Text('${entry.value} reports'),
          trailing: Text(
            '${trend > 0 ? '+' : trend < 0 ? '-' : ''}$trendPercent%',
            style: TextStyle(
              color: trend > 0
                  ? Colors.green
                  : trend < 0
                      ? Colors.red
                      : Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Build resolution time chart data
  BarChartData _buildResolutionTimeChartData() {
    // Mock resolution time data by category
    final categories = ['Garbage', 'Roads', 'Water', 'Electric'];
    final times = [24, 48, 36, 18]; // hours

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: 60,
      barTouchData: BarTouchData(enabled: true),
      titlesData: FlTitlesData(
        show: true,
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (double value, TitleMeta meta) {
              final index = value.toInt();
              if (index < categories.length) {
                return Text(categories[index],
                    style: const TextStyle(fontSize: 12));
              }
              return const Text('');
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return Text('${value.toInt()}h',
                  style: const TextStyle(fontSize: 12));
            },
          ),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      barGroups: List.generate(categories.length, (index) {
        return BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: times[index].toDouble(),
              color: Colors.orange[400],
              width: 30,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        );
      }),
    );
  }

  /// Build SLA compliance widget
  Widget _buildSLACompliance() {
    final slaData = [
      {
        'category': 'Critical Issues',
        'target': 4,
        'actual': 3.5,
        'compliance': 87
      },
      {
        'category': 'High Priority',
        'target': 24,
        'actual': 22,
        'compliance': 92
      },
      {
        'category': 'Medium Priority',
        'target': 72,
        'actual': 68,
        'compliance': 94
      },
      {
        'category': 'Low Priority',
        'target': 168,
        'actual': 145,
        'compliance': 86
      },
    ];

    return Column(
      children: slaData.map((data) {
        final compliance = data['compliance'] as int;
        final isGood = compliance >= 90;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['category'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Target: ${data['target']}h | Actual: ${data['actual']}h',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LinearProgressIndicator(
                  value: compliance / 100,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isGood ? Colors.green : Colors.orange,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isGood ? Colors.green : Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$compliance%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// Build department performance widget
  Widget _buildDepartmentPerformance() {
    final departments = [
      {'name': 'Sanitation', 'completed': 45, 'pending': 12, 'efficiency': 79},
      {
        'name': 'Public Works',
        'completed': 38,
        'pending': 18,
        'efficiency': 68
      },
      {'name': 'Water Supply', 'completed': 32, 'pending': 8, 'efficiency': 80},
      {'name': 'Electricity', 'completed': 28, 'pending': 5, 'efficiency': 85},
    ];

    return Column(
      children: departments.map((dept) {
        final efficiency = dept['efficiency'] as int;
        final color = efficiency >= 80
            ? Colors.green
            : efficiency >= 70
                ? Colors.orange
                : Colors.red;

        return ListTile(
          title: Text(dept['name'] as String),
          subtitle: Text(
            'Completed: ${dept['completed']}, Pending: ${dept['pending']}',
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '$efficiency%',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Build quality metrics widget
  Widget _buildQualityMetrics() {
    final metrics = [
      {'name': 'Citizen Satisfaction', 'value': 4.2, 'max': 5.0, 'unit': '/5'},
      {'name': 'First-time Resolution', 'value': 78, 'max': 100, 'unit': '%'},
      {'name': 'Reopened Reports', 'value': 5, 'max': 100, 'unit': '%'},
      {'name': 'Response Time', 'value': 2.5, 'max': 24, 'unit': 'h'},
    ];

    return Column(
      children: metrics.map((metric) {
        final value = metric['value'] as num;
        final max = metric['max'] as num;
        final percentage = (value / max * 100).clamp(0, 100).toInt();
        final isGood = metric['name'] == 'Reopened Reports'
            ? percentage <= 10
            : percentage >= 70;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  metric['name'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Expanded(
                flex: 2,
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isGood ? Colors.green : Colors.orange,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$value${metric['unit']}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// Get status color
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'new':
      case 'reported':
        return Colors.orange;
      case 'assigned':
        return Colors.blue;
      case 'in_progress':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  /// Get priority color
  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
