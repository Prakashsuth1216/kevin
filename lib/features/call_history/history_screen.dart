import 'package:flutter/material.dart';
import '../../shared/utils/constants.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/call_card.dart';
import '../../shared/widgets/kevin_app_bar.dart';

/// Full call history screen with search, filters, and date grouping.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.onCallTap,
  });

  final void Function(String callId)? onCallTap;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  CallFilter _selectedFilter = CallFilter.all;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isRefreshing = false;

  // Demo data
  final List<Map<String, dynamic>> _allCalls = [
    {
      'id': '1',
      'callerName': 'Rahul Sharma',
      'callerNumber': '9876543210',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 15)),
      'wasHandledByKevin': true,
      'summary': 'Asked about meeting time tomorrow.',
      'duration': const Duration(minutes: 2, seconds: 34),
    },
    {
      'id': '2',
      'callerName': 'Priya Patel',
      'callerNumber': '9123456789',
      'timestamp': DateTime.now().subtract(const Duration(hours: 1)),
      'wasHandledByKevin': true,
      'summary': 'Left a message about the project deadline.',
      'duration': const Duration(minutes: 1, seconds: 12),
    },
    {
      'id': '3',
      'callerName': '',
      'callerNumber': '+918023456789',
      'timestamp': DateTime.now().subtract(const Duration(hours: 3)),
      'wasHandledByKevin': false,
      'summary': '',
      'duration': const Duration(seconds: 0),
      'isMissed': true,
    },
    {
      'id': '4',
      'callerName': 'Mom',
      'callerNumber': '9988776655',
      'timestamp': DateTime.now().subtract(const Duration(hours: 5)),
      'wasHandledByKevin': true,
      'summary': 'Called to check on you. Kevin said you\'re busy.',
      'duration': const Duration(minutes: 1, seconds: 45),
    },
    {
      'id': '5',
      'callerName': 'Delivery Partner',
      'callerNumber': '7788990011',
      'timestamp': DateTime.now().subtract(const Duration(hours: 8)),
      'wasHandledByKevin': true,
      'summary': 'Package delivery confirmation.',
      'duration': const Duration(minutes: 0, seconds: 52),
    },
    {
      'id': '6',
      'callerName': 'Amit Kumar',
      'callerNumber': '9112233445',
      'timestamp': DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      'wasHandledByKevin': true,
      'summary': 'Discussed project timeline.',
      'duration': const Duration(minutes: 3, seconds: 10),
    },
    {
      'id': '7',
      'callerName': '',
      'callerNumber': '+919988112233',
      'timestamp': DateTime.now().subtract(const Duration(days: 1, hours: 6)),
      'wasHandledByKevin': false,
      'summary': '',
      'duration': const Duration(seconds: 0),
      'isMissed': true,
    },
    {
      'id': '8',
      'callerName': 'Office Reception',
      'callerNumber': '04412345678',
      'timestamp': DateTime.now().subtract(const Duration(days: 3)),
      'wasHandledByKevin': true,
      'summary': 'Courier arrived. Kevin took the details.',
      'duration': const Duration(minutes: 1, seconds: 5),
    },
    {
      'id': '9',
      'callerName': 'Bank',
      'callerNumber': '18001234567',
      'timestamp': DateTime.now().subtract(const Duration(days: 5)),
      'wasHandledByKevin': false,
      'summary': '',
      'duration': const Duration(seconds: 0),
      'isMissed': true,
    },
  ];

  List<Map<String, dynamic>> get _filteredCalls {
    var calls = _allCalls;

    // Apply filter
    switch (_selectedFilter) {
      case CallFilter.kevinHandled:
        calls = calls
            .where((c) => c['wasHandledByKevin'] == true)
            .toList();
        break;
      case CallFilter.missed:
        calls = calls.where((c) => c['isMissed'] == true).toList();
        break;
      case CallFilter.all:
        break;
    }

    // Apply search
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      calls = calls.where((c) {
        final name = (c['callerName'] as String? ?? '').toLowerCase();
        final number = (c['callerNumber'] as String? ?? '').toLowerCase();
        final summary = (c['summary'] as String? ?? '').toLowerCase();
        return name.contains(q) || number.contains(q) || summary.contains(q);
      }).toList();
    }

    return calls;
  }

  /// Group calls by date.
  Map<String, List<Map<String, dynamic>>> get _groupedCalls {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final call in _filteredCalls) {
      final key =
          Formatters.dateGroupKey(call['timestamp'] as DateTime);
      grouped.putIfAbsent(key, () => []).add(call);
    }
    return grouped;
  }

  Future<void> _onRefresh() async {
    setState(() => _isRefreshing = true);
    // Simulate refresh
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) setState(() => _isRefreshing = false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grouped = _groupedCalls;

    return Scaffold(
      appBar: const KevinAppBar(title: 'Call History'),
      body: Column(
        children: [
          // ── Search Bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search calls...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest
                    .withOpacity(0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // ── Filter Chips ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: CallFilter.values.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(_filterLabel(filter)),
                    selected: isSelected,
                    onSelected: (_) =>
                        setState(() => _selectedFilter = filter),
                    selectedColor: AppConstants.primaryBlue.withOpacity(0.15),
                    checkmarkColor: AppConstants.primaryBlue,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppConstants.primaryBlue
                          : AppConstants.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: isSelected
                          ? AppConstants.primaryBlue.withOpacity(0.3)
                          : Colors.transparent,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // ── Call List ──
          Expanded(
            child: grouped.isEmpty
                ? _EmptyHistoryState(filter: _selectedFilter)
                : RefreshIndicator(
                    onRefresh: _onRefresh,
                    color: AppConstants.primaryBlue,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: grouped.length,
                      itemBuilder: (context, groupIndex) {
                        final groupKey =
                            grouped.keys.elementAt(groupIndex);
                        final calls = grouped[groupKey]!;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Date group header
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  20, 16, 20, 8),
                              child: Text(
                                groupKey,
                                style:
                                    theme.textTheme.labelLarge?.copyWith(
                                  color: AppConstants.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            // Calls in group
                            ...calls.map((call) => CallCard(
                                  callerName:
                                      call['callerName'] as String? ?? '',
                                  callerNumber:
                                      call['callerNumber'] as String? ??
                                          'Unknown',
                                  timestamp: call['timestamp'] as DateTime,
                                  wasHandledByKevin:
                                      call['wasHandledByKevin'] as bool? ??
                                          false,
                                  summary: call['summary'] as String?,
                                  duration: call['duration'] as Duration?,
                                  onTap: () => widget.onCallTap
                                      ?.call(call['id'] as String),
                                )),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _filterLabel(CallFilter filter) {
    switch (filter) {
      case CallFilter.all:
        return 'All';
      case CallFilter.kevinHandled:
        return 'Kevin Handled';
      case CallFilter.missed:
        return 'Missed';
    }
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({required this.filter});

  final CallFilter filter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppConstants.primaryBlue.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconForFilter(filter),
                size: 48,
                color: AppConstants.primaryBlue.withOpacity(0.4),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _titleForFilter(filter),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _subtitleForFilter(filter),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppConstants.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForFilter(CallFilter f) {
    switch (f) {
      case CallFilter.all:
        return Icons.phone_rounded;
      case CallFilter.kevinHandled:
        return Icons.smart_toy_rounded;
      case CallFilter.missed:
        return Icons.phone_missed_rounded;
    }
  }

  String _titleForFilter(CallFilter f) {
    switch (f) {
      case CallFilter.all:
        return 'No calls yet';
      case CallFilter.kevinHandled:
        return 'No Kevin-handled calls';
      case CallFilter.missed:
        return 'No missed calls';
    }
  }

  String _subtitleForFilter(CallFilter f) {
    switch (f) {
      case CallFilter.all:
        return 'Your call history will appear here';
      case CallFilter.kevinHandled:
        return 'Calls handled by Kevin will show here';
      case CallFilter.missed:
        return 'Great! You haven\'t missed any calls';
    }
  }
}
