import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

/// Chat-bubble style widget for displaying transcript entries.
class TranscriptBubble extends StatelessWidget {
  const TranscriptBubble({
    super.key,
    required this.message,
    required this.isKevin,
    this.timestamp,
    this.showTimestamp = false,
  });

  final String message;
  final bool isKevin;
  final DateTime? timestamp;
  final bool showTimestamp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final kevinColor = isDark
        ? AppConstants.primaryBlue.withOpacity(0.3)
        : AppConstants.kevinBubble;
    final callerColor = isDark
        ? Colors.grey.shade800
        : AppConstants.callerBubble;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment:
            isKevin ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isKevin) ...[
            _KevinAvatar(size: 28),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isKevin ? kevinColor : callerColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft:
                      isKevin ? const Radius.circular(4) : const Radius.circular(16),
                  bottomRight:
                      isKevin ? const Radius.circular(16) : const Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Speaker label
                  Text(
                    isKevin ? 'Kevin' : 'Caller',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isKevin
                          ? AppConstants.primaryBlue
                          : AppConstants.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Message body
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.white : AppConstants.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  // Timestamp
                  if (showTimestamp && timestamp != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      Formatters.time(timestamp!),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppConstants.textSecondary.withOpacity(0.7),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!isKevin) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 14,
              backgroundColor: AppConstants.callerBubble,
              child: const Icon(
                Icons.person_rounded,
                size: 16,
                color: AppConstants.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small Kevin avatar for transcript bubbles.
class _KevinAvatar extends StatelessWidget {
  const _KevinAvatar({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppConstants.primaryBlue, AppConstants.accentTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size / 2),
      ),
      child: Center(
        child: Text(
          'K',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
