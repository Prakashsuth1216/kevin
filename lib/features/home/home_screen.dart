import 'package:flutter/material.dart';
import '../../shared/utils/constants.dart';
import 'widgets/kevin_status.dart';
import 'widgets/recent_calls.dart';

/// Main dashboard screen — the first screen users see.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.onNavigateToHistory,
    this.onNavigateToSettings,
    this.onNavigateToCallDetail,
  });

  final VoidCallback? onNavigateToHistory;
  final VoidCallback? onNavigateToSettings;
  final void Function(String callId)? onNavigateToCallDetail;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  KevinStatus _kevinStatus = KevinStatus.active;
  bool _kevinEnabled = true;

  // Demo data for recent calls
  final List<Map<String, dynamic>> _recentCalls = [
    {
      'id': '1',
      'callerName': 'Rahul Sharma',
      'callerNumber': '9876543210',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 15)),
      'wasHandledByKevin': true,
      'summary': 'Asked about meeting time tomorrow. Kevin shared your calendar.',
      'duration': const Duration(minutes: 2, seconds: 34),
    },
    {
      'id': '2',
      'callerName': 'Priya Patel',
      'callerNumber': '9123456789',
      'timestamp': DateTime.now().subtract(const Duration(hours: 1)),
      'wasHandledByKevin': true,
      'summary': 'Left a message about the project deadline extension.',
      'duration': const Duration(minutes: 1, seconds: 12),
    },
    {
      'id': '3',
      'callerName': '',
      'callerNumber': '+91 80 2345 6789',
      'timestamp': DateTime.now().subtract(const Duration(hours: 3)),
      'wasHandledByKevin': false,
      'summary': 'Missed call',
      'duration': const Duration(seconds: 0),
    },
    {
      'id': '4',
      'callerName': 'Mom',
      'callerNumber': '9988776655',
      'timestamp': DateTime.now().subtract(const Duration(hours: 5)),
      'wasHandledByKevin': true,
      'summary': 'Called to check on you. Kevin said you\'re in a meeting.',
      'duration': const Duration(minutes: 1, seconds: 45),
    },
    {
      'id': '5',
      'callerName': 'Delivery Partner',
      'callerNumber': '7788990011',
      'timestamp':
          DateTime.now().subtract(const Duration(hours: 8)),
      'wasHandledByKevin': true,
      'summary': 'Package delivery confirmation. Kevin provided address.',
      'duration': const Duration(minutes: 0, seconds: 52),
    },
  ];

  void _toggleKevin() {
    setState(() {
      _kevinEnabled = !_kevinEnabled;
      _kevinStatus =
          _kevinEnabled ? KevinStatus.active : KevinStatus.sleeping;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildDashboard(theme),
          // History and Settings are navigated via GoRouter externally;
          // we show placeholders here for the bottom nav
          const Center(child: Text('History')),
          const Center(child: Text('Settings')),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: widget.onNavigateToSettings,
              backgroundColor: AppConstants.primaryBlue,
              child: const Icon(Icons.tune_rounded, color: Colors.white),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          if (index == 1) {
            widget.onNavigateToHistory?.call();
          } else if (index == 2) {
            widget.onNavigateToSettings?.call();
          } else {
            setState(() => _currentIndex = index);
          }
        },
        elevation: 1,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(ThemeData theme) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // ── App Bar ──
          SliverAppBar(
            floating: true,
            snap: true,
            elevation: 0,
            backgroundColor: theme.colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppConstants.primaryBlue,
                        AppConstants.accentTeal,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Text(
                      'K',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Kevin',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            actions: [
              // Enable/Disable toggle
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Switch(
                  value: _kevinEnabled,
                  onChanged: (val) => _toggleKevin(),
                  activeColor: AppConstants.kevinActive,
                  activeTrackColor: AppConstants.kevinActive.withOpacity(0.3),
                ),
              ),
            ],
          ),

          // ── Kevin Status Avatar ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 24),
              child: Center(
                child: KevinStatusWidget(
                  status: _kevinStatus,
                  onToggle: _toggleKevin,
                  size: AppConstants.kevinAvatarSize,
                ),
              ),
            ),
          ),

          // ── Quick Stats ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _StatCard(
                    icon: Icons.smart_toy_rounded,
                    label: 'Handled Today',
                    value: '4',
                    color: AppConstants.primaryBlue,
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    icon: Icons.phone_missed_rounded,
                    label: 'Missed',
                    value: '1',
                    color: AppConstants.errorRed,
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    icon: Icons.timer_rounded,
                    label: 'Avg Duration',
                    value: '1m 23s',
                    color: AppConstants.accentTeal,
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── Recent Calls ──
          SliverToBoxAdapter(
            child: RecentCallsWidget(
              recentCalls: _recentCalls,
              onCallTap: (id) => widget.onNavigateToCallDetail?.call(id),
              onViewAll: widget.onNavigateToHistory,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

/// Small stat card for the dashboard overview.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppConstants.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
