import 'package:flutter/material.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/call_card.dart';

/// Widget displaying the most recent calls handled by Kevin.
class RecentCallsWidget extends StatelessWidget {
  const RecentCallsWidget({
    super.key,
    required this.recentCalls,
    this.onCallTap,
    this.onViewAll,
  });

  /// List of recent call data maps.
  /// Expected keys: callerName, callerNumber, timestamp, wasHandledByKevin,
  /// summary, duration, id
  final List<Map<String, dynamic>> recentCalls;
  final void Function(String callId)? onCallTap;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section Header ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 20,
                    color: AppConstants.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Recent Calls',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppConstants.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              if (onViewAll != null)
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'View All',
                    style: TextStyle(
                      color: AppConstants.primaryBlue,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Call List or Empty State ──
        if (recentCalls.isEmpty)
          _EmptyState()
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentCalls.length,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            itemBuilder: (context, index) {
              final call = recentCalls[index];
              return CallCard(
                callerName: call['callerName'] as String? ?? '',
                callerNumber: call['callerNumber'] as String? ?? 'Unknown',
                timestamp: call['timestamp'] as DateTime? ?? DateTime.now(),
                wasHandledByKevin:
                    call['wasHandledByKevin'] as bool? ?? false,
                summary: call['summary'] as String?,
                duration: call['duration'] as Duration?,
                compact: true,
                onTap: onCallTap != null
                    ? () => onCallTap!(call['id'] as String? ?? '')
                    : null,
              );
            },
          ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.phone_in_talk_rounded,
            size: 48,
            color: AppConstants.textSecondary.withOpacity(0.4),
          ),
          const SizedBox(height: 12),
          Text(
            'No recent calls',
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppConstants.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kevin will show handled calls here',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppConstants.textSecondary.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
