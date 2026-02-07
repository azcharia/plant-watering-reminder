import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/care_history_analytics_service.dart';
import '../services/logger_service.dart';
import '../models/care_event.dart';
import '../utils/animation_utils.dart';
import '../utils/feedback_utils.dart';

class CareHistoryAnalyticsScreen extends StatefulWidget {
  final String plantId;
  final String plantName;

  const CareHistoryAnalyticsScreen({
    super.key,
    required this.plantId,
    required this.plantName,
  });

  @override
  State<CareHistoryAnalyticsScreen> createState() =>
      _CareHistoryAnalyticsScreenState();
}

class _CareHistoryAnalyticsScreenState extends State<CareHistoryAnalyticsScreen>
    with TickerProviderStateMixin {
  final CareHistoryAnalyticsService _analyticsService =
      CareHistoryAnalyticsService();
  final LoggerService _logger = LoggerService();

  late TabController _tabController;
  bool _isLoading = true;

  List<CareHistoryPoint> _careHistoryData = [];
  List<GrowthTrackingData> _growthData = [];
  List<CareAchievement> _achievements = [];
  Map<DateTime, List<CareEvent>> _calendarData = {};

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAnalyticsData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalyticsData() async {
    try {
      setState(() => _isLoading = true);

      final careHistory = await _analyticsService.getCareHistoryChart(
        widget.plantId,
      );
      final growthData = await _analyticsService.getGrowthTrackingData(
        widget.plantId,
      );
      final achievements = await _analyticsService.getCareAchievements(
        widget.plantId,
      );
      final calendarData = await _analyticsService.getCareCalendarData(
        widget.plantId,
      );

      setState(() {
        _careHistoryData = careHistory;
        _growthData = growthData;
        _achievements = achievements;
        _calendarData = calendarData;
        _isLoading = false;
      });
    } catch (e) {
      _logger.error('Error loading analytics data: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(
          context,
          'Failed to load analytics data',
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.plantName} Analytics'),
        backgroundColor: Colors.green.shade50,
        foregroundColor: Colors.green.shade800,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.green.shade800,
          unselectedLabelColor: Colors.green.shade400,
          indicatorColor: Colors.green.shade600,
          tabs: const [
            Tab(icon: Icon(Icons.show_chart), text: 'History'),
            Tab(icon: Icon(Icons.trending_up), text: 'Growth'),
            Tab(icon: Icon(Icons.emoji_events), text: 'Achievements'),
            Tab(icon: Icon(Icons.calendar_today), text: 'Calendar'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.green.shade50, Colors.white],
          ),
        ),
        child:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCareHistoryTab(),
                    _buildGrowthTrackingTab(),
                    _buildAchievementsTab(),
                    _buildCalendarTab(),
                  ],
                ),
      ),
    );
  }

  Widget _buildCareHistoryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Care History (Last 30 Days)', Icons.show_chart),
          const SizedBox(height: 16),
          _buildCareHistoryChart(),
          const SizedBox(height: 24),
          _buildCareTypeBreakdown(),
        ],
      ),
    );
  }

  Widget _buildGrowthTrackingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Growth Tracking', Icons.trending_up),
          const SizedBox(height: 16),
          _buildGrowthChart(),
          const SizedBox(height: 24),
          _buildGrowthInsights(),
        ],
      ),
    );
  }

  Widget _buildAchievementsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Care Achievements', Icons.emoji_events),
          const SizedBox(height: 16),
          _buildAchievementsList(),
        ],
      ),
    );
  }

  Widget _buildCalendarTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Care Calendar', Icons.calendar_today),
          const SizedBox(height: 16),
          _buildCareCalendar(),
          if (_selectedDay != null) ...[
            const SizedBox(height: 24),
            _buildSelectedDayEvents(),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.green.shade600, size: 28),
        const SizedBox(width: 12),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.green.shade800,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildCareHistoryChart() {
    if (_careHistoryData.isEmpty) {
      return _buildEmptyState('No care history data available');
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: CustomPaint(
                painter: CareHistoryChartPainter(_careHistoryData),
                size: const Size(double.infinity, 200),
              ),
            ),
            const SizedBox(height: 16),
            _buildChartLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildChartLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildLegendItem('Care Events', Colors.green.shade600),
        _buildLegendItem('Peak Days', Colors.green.shade800),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildCareTypeBreakdown() {
    final careTypes = <String, int>{};
    for (final point in _careHistoryData) {
      for (final type in point.careTypes) {
        careTypes[type] = (careTypes[type] ?? 0) + 1;
      }
    }

    if (careTypes.isEmpty) {
      return _buildEmptyState('No care type data available');
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Care Type Breakdown',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...careTypes.entries.map(
              (entry) => _buildCareTypeItem(
                entry.key,
                entry.value,
                careTypes.values.reduce((a, b) => a + b),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCareTypeItem(String type, int count, int total) {
    final percentage = (count / total * 100).round();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                type.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '$count ($percentage%)',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: count / total,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthChart() {
    if (_growthData.isEmpty) {
      return _buildEmptyState('No growth tracking data available');
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: CustomPaint(
                painter: GrowthTrackingChartPainter(_growthData),
                size: const Size(double.infinity, 200),
              ),
            ),
            const SizedBox(height: 16),
            _buildGrowthLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildGrowthLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildLegendItem('Health Score', Colors.blue.shade600),
        _buildLegendItem('Care Events', Colors.green.shade600),
      ],
    );
  }

  Widget _buildGrowthInsights() {
    if (_growthData.isEmpty) return const SizedBox.shrink();

    final avgHealthScore =
        _growthData.map((d) => d.healthScore).reduce((a, b) => a + b) /
        _growthData.length;
    final trend =
        _growthData.length > 1
            ? _growthData.last.healthScore - _growthData.first.healthScore
            : 0.0;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Growth Insights',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInsightItem(
              'Average Health Score',
              '${avgHealthScore.toStringAsFixed(1)}%',
              Icons.favorite,
              Colors.red.shade400,
            ),
            _buildInsightItem(
              'Health Trend',
              trend > 0
                  ? '+${trend.toStringAsFixed(1)}%'
                  : '${trend.toStringAsFixed(1)}%',
              trend > 0 ? Icons.trending_up : Icons.trending_down,
              trend > 0 ? Colors.green.shade400 : Colors.orange.shade400,
            ),
            _buildInsightItem(
              'Total Care Events',
              '${_growthData.length}',
              Icons.eco,
              Colors.green.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementsList() {
    if (_achievements.isEmpty) {
      return _buildEmptyState('No achievements data available');
    }

    return Column(
      children:
          _achievements
              .map((achievement) => _buildAchievementCard(achievement))
              .toList(),
    );
  }

  Widget _buildAchievementCard(CareAchievement achievement) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color:
                    achievement.isUnlocked
                        ? Colors.green.shade100
                        : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  achievement.icon,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color:
                          achievement.isUnlocked
                              ? Colors.green.shade800
                              : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    achievement.description,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: achievement.progress / achievement.target,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      achievement.isUnlocked
                          ? Colors.green.shade600
                          : Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${achievement.progress}/${achievement.target}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (achievement.isUnlocked)
              Icon(Icons.check_circle, color: Colors.green.shade600, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCareCalendar() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: TableCalendar<CareEvent>(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          eventLoader: (day) => _calendarData[day] ?? [],
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.monday,
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            markerDecoration: BoxDecoration(
              color: Colors.green.shade600,
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: Colors.green.shade400,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: Colors.green.shade200,
              shape: BoxShape.circle,
            ),
          ),
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: TextStyle(
              color: Colors.green.shade800,
              fontWeight: FontWeight.bold,
            ),
          ),
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
          },
        ),
      ),
    );
  }

  Widget _buildSelectedDayEvents() {
    final events = _calendarData[_selectedDay] ?? [];

    if (events.isEmpty) {
      return Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            'No care events on ${_selectedDay!.day}/${_selectedDay!.month}/${_selectedDay!.year}',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      );
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Care Events - ${_selectedDay!.day}/${_selectedDay!.month}/${_selectedDay!.year}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...events.map((event) => _buildEventItem(event)),
          ],
        ),
      ),
    );
  }

  Widget _buildEventItem(CareEvent event) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(
            _getCareTypeIcon(event.type),
            color: Colors.green.shade600,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.type.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (event.note != null && event.note!.isNotEmpty)
                  Text(
                    event.note!,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
              ],
            ),
          ),
          Text(
            '${event.timestamp.hour}:${event.timestamp.minute.toString().padLeft(2, '0')}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  IconData _getCareTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'watering':
        return Icons.water_drop;
      case 'fertilizing':
        return Icons.eco;
      case 'pruning':
        return Icons.content_cut;
      case 'repotting':
        return Icons.grass;
      default:
        return Icons.eco;
    }
  }

  Widget _buildEmptyState(String message) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Custom painter for care history chart
class CareHistoryChartPainter extends CustomPainter {
  final List<CareHistoryPoint> data;

  CareHistoryChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint =
        Paint()
          ..color = Colors.green.shade600
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;

    final fillPaint =
        Paint()
          ..color = Colors.green.shade100
          ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    final maxCareCount = data
        .map((d) => d.careCount)
        .reduce((a, b) => a > b ? a : b);
    if (maxCareCount == 0) return;

    final stepX = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - (data[i].careCount / maxCareCount * size.height);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Draw data points
    final pointPaint =
        Paint()
          ..color = Colors.green.shade800
          ..style = PaintingStyle.fill;

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - (data[i].careCount / maxCareCount * size.height);
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Custom painter for growth tracking chart
class GrowthTrackingChartPainter extends CustomPainter {
  final List<GrowthTrackingData> data;

  GrowthTrackingChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final healthPaint =
        Paint()
          ..color = Colors.blue.shade600
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;

    final path = Path();
    final stepX = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - (data[i].healthScore / 100 * size.height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, healthPaint);

    // Draw data points
    final pointPaint =
        Paint()
          ..color = Colors.blue.shade800
          ..style = PaintingStyle.fill;

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - (data[i].healthScore / 100 * size.height);
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
