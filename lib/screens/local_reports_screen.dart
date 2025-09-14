import 'package:flutter/material.dart';
import '../database/local_database.dart';

class LocalReportsScreen extends StatefulWidget {
  const LocalReportsScreen({super.key});

  @override
  State<LocalReportsScreen> createState() => _LocalReportsScreenState();
}

class _LocalReportsScreenState extends State<LocalReportsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _reports = [];
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      List<Map<String, dynamic>> rows;
      if (_filter == 'all') {
        rows = await LocalDatabase.instance.fetchReports(limit: 200);
      } else {
        rows = await LocalDatabase.instance.fetchReportsByStatus(_filter, limit: 200);
      }
      setState(() {
        _reports = rows;
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(String id, String status) async {
    await LocalDatabase.instance.updateReportStatus(id, status);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Updated status to $status'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Reports'),
        backgroundColor: Colors.green.shade800,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _chip('all'),
                _chip('submitted'),
                _chip('in_progress'),
                _chip('completed'),
                _chip('rejected'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _reports.isEmpty
                    ? const Center(child: Text('No reports found'))
                    : ListView.builder(
                        itemCount: _reports.length,
                        itemBuilder: (context, index) {
                          final r = _reports[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
                              title: Text(r['category'] ?? 'Report'),
                              subtitle: Text(
                                'Status: ${r['status']}\nLat: ${r['latitude']?.toStringAsFixed(4)}  Lng: ${r['longitude']?.toStringAsFixed(4)}\n${r['description'] ?? ''}',
                              ),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) => _changeStatus(r['id'] as String, v),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'submitted', child: Text('Mark Submitted')),
                                  PopupMenuItem(value: 'in_progress', child: Text('Mark In Progress')),
                                  PopupMenuItem(value: 'completed', child: Text('Mark Completed')),
                                  PopupMenuItem(value: 'rejected', child: Text('Mark Rejected')),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String v) {
    final selected = _filter == v;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(v.toUpperCase()),
        selected: selected,
        onSelected: (_) {
          setState(() => _filter = v);
          _load();
        },
        selectedColor: Colors.green.shade100,
        checkmarkColor: Colors.green.shade800,
      ),
    );
  }
}
