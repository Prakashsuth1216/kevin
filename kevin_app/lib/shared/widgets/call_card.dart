import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

/// Reusable card widget for displaying a call record.
class CallCard extends StatelessWidget {
  const CallCard({
    super.key,
    required this.callerName,
    required this.callerNumber,
    required this.timestamp,
    required this.wasHandledByKevin,
    this.summary,
    this.duration,
    this.onTap,
    this.onLongPress,
    this.compact = false,
  });

  final String callerName;
  final String callerNumber;
  final DateTime timestamp;
  final bool wasHandledByKevin;
  final String? summary;
  final Duration? duration;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: compact
          ? const EdgeInsets.symmetric(horizontal: 0, vertical: 4)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ── Avatar ──
              _buildAvatar(theme),
              const SizedBox(width: 14),

              // ── Info ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name & Time Row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            callerName.isNotEmpty ? callerName : callerNumber,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          Formatters.time(timestamp),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppConstants.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),

                    // Number (if name exists)
                    if (callerName.isNotEmpty) ...[
                      Text(
                        Formatters.phoneNumber(callerNumber),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppConstants.textSecondary,
                        ),
                      ),
                    ],

                    // Summary
                    if (summary != null && summary!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (wasHandledByKevin) ...[
                            const _KevinBadge(),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              Formatters.truncate(summary!, maxLength: 50),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppConstants.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ] else if (wasHandledByKevin) ...[
                      const SizedBox(height: 4),
                      const _KevinBadge(),
                    ],

                    // Duration
                    if (duration != null && !compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        Formatters.duration(duration!),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppConstants.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // ── Chevron ──
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppConstants.textSecondary.withOpacity(0.5),
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme) {
    return CircleAvatar(
      radius: compact ? 20 : 24,
      backgroundColor: wasHandledByKevin
          ? AppConstants.primaryBlue.withOpacity(0.1)
          : theme.colorScheme.surfaceContainerHighest,
      child: wasHandledByKevin
          ? Icon(
              Icons.smart_toy_rounded,
              color: AppConstants.primaryBlue,
              size: compact ? 20 : 24,
            )
          : Text(
              Formatters.initials(
                  callerName.isNotEmpty ? callerName : callerNumber),
              style: TextStyle(
                color: AppConstants.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 14 : 16,
              ),
            ),
    );
  }
}

/// Small badge indicating Kevin handled the call.
class _KevinBadge extends StatelessWidget {
  const _KevinBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppConstants.primaryBlue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.smart_toy_rounded,
            size: 10,
            color: AppConstants.primaryBlue,
          ),
          const SizedBox(width: 3),
          Text(
            'Kevin',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppConstants.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }
}
