import 'package:flutter/material.dart';
import '../../../shared/utils/constants.dart';

/// Animated Kevin status widget showing avatar with pulsing ring animation.
class KevinStatusWidget extends StatefulWidget {
  const KevinStatusWidget({
    super.key,
    required this.status,
    this.onToggle,
    this.size = 120,
  });

  final KevinStatus status;
  final VoidCallback? onToggle;
  final double size;

  @override
  State<KevinStatusWidget> createState() => _KevinStatusWidgetState();
}

class _KevinStatusWidgetState extends State<KevinStatusWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: AppConstants.pulseAnimationDuration,
    );

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _updateAnimations();
  }

  @override
  void didUpdateWidget(KevinStatusWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _updateAnimations();
    }
  }

  void _updateAnimations() {
    if (widget.status == KevinStatus.active ||
        widget.status == KevinStatus.handlingCall) {
      _pulseController.repeat(reverse: true);
      _rotationController.repeat();
    } else {
      _pulseController.stop();
      _pulseController.reset();
      _rotationController.stop();
      _rotationController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = widget.status.color;
    final size = widget.size;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Animated Avatar ──
        SizedBox(
          width: size * 1.4,
          height: size * 1.4,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulsing ring
              if (widget.status == KevinStatus.active ||
                  widget.status == KevinStatus.handlingCall)
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: size + 20,
                        height: size + 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                statusColor.withOpacity(_opacityAnimation.value),
                            width: 3,
                          ),
                        ),
                      ),
                    );
                  },
                ),

              // Second ring (outer)
              if (widget.status == KevinStatus.handlingCall)
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value * 1.1,
                      child: Container(
                        width: size + 40,
                        height: size + 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: statusColor
                                .withOpacity(_opacityAnimation.value * 0.5),
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  },
                ),

              // Gradient ring
              AnimatedBuilder(
                animation: _rotationController,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _rotationController.value * 2 * 3.14159,
                    child: Container(
                      width: size + 8,
                      height: size + 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            statusColor,
                            statusColor.withOpacity(0.1),
                            statusColor,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Main avatar circle
              GestureDetector(
                onTap: widget.onToggle,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppConstants.primaryBlue,
                        AppConstants.accentTeal,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'K',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size * 0.4,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ),

              // Status dot
              Positioned(
                bottom: (size * 1.4 - size) / 2 + 4,
                right: (size * 1.4 - size) / 2 + 4,
                child: AnimatedContainer(
                  duration: AppConstants.fadeAnimationDuration,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colorScheme.surface,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withOpacity(0.4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Status Text ──
        AnimatedSwitcher(
          duration: AppConstants.fadeAnimationDuration,
          child: Text(
            '${widget.status.emoji}  ${widget.status.label}',
            key: ValueKey(widget.status),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ),

        const SizedBox(height: 4),

        // ── Subtitle ──
        AnimatedSwitcher(
          duration: AppConstants.fadeAnimationDuration,
          child: Text(
            _subtitleForStatus(widget.status),
            key: ValueKey('sub_${widget.status}'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppConstants.textSecondary,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // ── "Hey Kevin" indicator ──
        if (widget.status == KevinStatus.active)
          _HeyKevinIndicator(pulseController: _pulseController),
      ],
    );
  }

  String _subtitleForStatus(KevinStatus status) {
    switch (status) {
      case KevinStatus.active:
        return 'Listening for "Hey Kevin"';
      case KevinStatus.sleeping:
        return 'Tap to activate Kevin';
      case KevinStatus.handlingCall:
        return 'Kevin is talking to a caller';
      case KevinStatus.disabled:
        return 'Kevin is turned off';
    }
  }
}

/// Animated "Hey Kevin" listening indicator.
class _HeyKevinIndicator extends StatelessWidget {
  const _HeyKevinIndicator({required this.pulseController});

  final AnimationController pulseController;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseController,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: AppConstants.primaryBlue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppConstants.primaryBlue
                  .withOpacity(0.1 + pulseController.value * 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.mic_rounded,
                size: 18,
                color: AppConstants.primaryBlue
                    .withOpacity(0.5 + pulseController.value * 0.5),
              ),
              const SizedBox(width: 8),
              Text(
                '"Hey Kevin"',
                style: TextStyle(
                  color: AppConstants.primaryBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(width: 8),
              // Animated sound bars
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final delay = i * 0.15;
                  final val =
                      ((pulseController.value + delay) % 1.0).clamp(0.3, 1.0);
                  return Container(
                    width: 3,
                    height: 8 + val * 10,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryBlue.withOpacity(val),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A helper that works like AnimatedBuilder but accepts any Listenable.
class AnimatedBuilder extends AnimatedWidget {
  const AnimatedBuilder({
    super.key,
    required super.listenable,
    required this.builder,
    this.child,
  });

  /// Alias to match common AnimatedBuilder API.
  AnimatedBuilder({
    Key? key,
    required Animation<double> animation,
    required this.builder,
    this.child,
  }) : super(key: key, listenable: animation);

  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;

  @override
  Widget build(BuildContext context) => builder(context, child);
}
