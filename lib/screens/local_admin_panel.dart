import 'package:flutter/material.dart';
import '../database/local_database.dart';

class LocalAdminPanel extends StatefulWidget {
  const LocalAdminPanel({super.key});

  @override
  State<LocalAdminPanel> createState() => _LocalAdminPanelState();
}

class _LocalAdminPanelState extends State<LocalAdminPanel> {
  bool _loadingReports = true;
  bool _loadingWorks = true;
  bool _loadingPenalties = true;

  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _works = [];
  List<Map<String, dynamic>> _penalties = [];

  String _reportFilter = 'all';
  String _workFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadReports(),
      _loadWorks(),
      _loadPenalties(),
    ]);
  }

  Future<void> _loadReports() async {
    setState(() => _loadingReports = true);
    try {
      List<Map<String, dynamic>> rows;
      if (_reportFilter == 'all') {
        rows = await LocalDatabase.instance.fetchReports(limit: 200);
      } else {
        rows = await LocalDatabase.instance.fetchReportsByStatus(_reportFilter, limit: 200);
      }
      setState(() => _reports = rows);
    } finally {
      setState(() => _loadingReports = false);
    }
  }

  Future<void> _loadWorks() async {
    setState(() => _loadingWorks = true);
    try {
      final rows = await LocalDatabase.instance.fetchWorks(limit: 200);
      setState(() => _works = rows);
    } finally {
      setState(() => _loadingWorks = false);
    }
  }

  Future<void> _loadPenalties() async {
    setState(() => _loadingPenalties = true);
    try {
      final rows = await LocalDatabase.instance.fetchPenalties(limit: 200);
      setState(() => _penalties = rows);
    } finally {
      setState(() => _loadingPenalties = false);
    }
  }

  Future<void> _updateReportStatus(String id, String status) async {
    await LocalDatabase.instance.updateReportStatus(id, status);
    await _loadReports();
  }

  Future<void> _updateWorkStatus(String id, String status) async {
    await LocalDatabase.instance.updateWorkStatus(id, status);
    await _loadWorks();
  }

  Future<void> _addPenalty({String? reportId, String? userId}) async {
    await LocalDatabase.instance.addPenalty(
      reportId: reportId,
      userId: userId,
      penaltyType: 'delay',
      penaltyPoints: 1,
      reason: 'Admin penalty (demo)',
    );
    await _loadPenalties();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Penalty added'), backgroundColor: Colors.orange),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Local Admin Panel'),
          backgroundColor: Colors.red.shade800,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Reports'),
              Tab(text: 'Works'),
              Tab(text: 'Penalties'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadAll,
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _buildReportsTab(),
            _buildWorksTab(),
            _buildPenaltiesTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsTab() {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _filterChip(_reportFilter, 'all', (v) => setState(() => _reportFilter = v), _loadReports),
              _filterChip(_reportFilter, 'submitted', (v) => setState(() => _reportFilter = v), _loadReports),
              _filterChip(_reportFilter, 'in_progress', (v) => setState(() => _reportFilter = v), _loadReports),
              _filterChip(_reportFilter, 'completed', (v) => setState(() => _reportFilter = v), _loadReports),
              _filterChip(_reportFilter, 'rejected', (v) => setState(() => _reportFilter = v), _loadReports),
            ],
          ),
        ),
        Expanded(
          child: _loadingReports
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _reports.length,
                  itemBuilder: (context, index) {
                    final r = _reports[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        title: Text(r['category'] ?? 'Report'),
                        subtitle: Text(
                          'Status: ${r['status']}\n${r['description'] ?? ''}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) => _updateReportStatus(r['id'] as String, v),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'submitted', child: Text('Submitted')),
                            PopupMenuItem(value: 'in_progress', child: Text('In Progress')),
                            PopupMenuItem(value: 'completed', child: Text('Completed')),
                            PopupMenuItem(value: 'rejected', child: Text('Rejected')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildWorksTab() {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _filterChip(_workFilter, 'all', (v) => setState(() => _workFilter = v), _loadWorks),
              _filterChip(_workFilter, 'assigned', (v) => setState(() => _workFilter = v), _loadWorks),
              _filterChip(_workFilter, 'in_progress', (v) => setState(() => _workFilter = v), _loadWorks),
              _filterChip(_workFilter, 'completed', (v) => setState(() => _workFilter = v), _loadWorks),
            ],
          ),
        ),
        Expanded(
          child: _loadingWorks
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _works.length,
                  itemBuilder: (context, index) {
                    final w = _works[index];
                    if (_workFilter != 'all' && w['status'] != _workFilter) return const SizedBox.shrink();
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        title: Text(w['title'] ?? 'Work'),
                        subtitle: Text(
                          'Status: ${w['status']}\n${w['description'] ?? ''}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) => _updateWorkStatus(w['id'] as String, v),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'assigned', child: Text('Assigned')),
                            PopupMenuItem(value: 'in_progress', child: Text('In Progress')),
                            PopupMenuItem(value: 'completed', child: Text('Completed')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPenaltiesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.gavel),
              label: const Text('Add Penalty (Demo)'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
              onPressed: () async {
                final reportId = _reports.isNotEmpty ? _reports.first['id'] as String? : null;
                await _addPenalty(reportId: reportId, userId: 'admin_1');
              },
            ),
          ),
        ),
        Expanded(
          child: _loadingPenalties
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _penalties.length,
                  itemBuilder: (context, index) {
                    final p = _penalties[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: const Icon(Icons.report_gmailerrorred, color: Colors.orange),
                        title: Text('Penalty: ${p['penalty_type']} (points: ${p['penalty_points']})'),
                        subtitle: Text('Reason: ${p['reason']}\nDate: ${p['created_at']?.toString().substring(0, 19)}'),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String current, String value, ValueChanged<String> setValue, Future<void> Function() reload) {
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(value.toUpperCase()),
        selected: selected,
        onSelected: (_) async {
          setValue(value);
          await reload();
        },
        selectedColor: Colors.red.shade100,
        checkmarkColor: Colors.red.shade800,
      ),
    );
  }
}
