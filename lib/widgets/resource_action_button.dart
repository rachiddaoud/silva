import 'package:flutter/material.dart';
import 'dart:async';

class ResourceActionButton extends StatefulWidget {
  final String? assetPath;
  final Widget? child;
  final VoidCallback onPressed;
  final double size;
  final double imageScale;
  final Color borderColor;
  final String tooltip;

  const ResourceActionButton({
    super.key,
    this.assetPath,
    this.child,
    required this.onPressed,
    this.size = 80,
    this.imageScale = 1.3,
    this.borderColor = Colors.white,
    this.tooltip = '',
  }) : assert(assetPath != null || child != null, 'Either assetPath or child must be provided');

  @override
  State<ResourceActionButton> createState() => _ResourceActionButtonState();
}

class _ResourceActionButtonState extends State<ResourceActionButton>
    with SingleTickerProviderStateMixin {
  bool _isOnCooldown = false;
  Timer? _cooldownTimer;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _handlePress() {
    if (_isOnCooldown) return;

    // Animate press
    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    // Execute callback
    widget.onPressed();

    // Start cooldown
    setState(() {
      _isOnCooldown = true;
    });

    _cooldownTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _isOnCooldown = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: GestureDetector(
          onTap: _handlePress,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Circle border
                Container(
                  width: widget.size * 0.75,
                  height: widget.size * 0.75,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _isOnCooldown
                          ? widget.borderColor.withValues(alpha: 0.3)
                          : widget.borderColor,
                      width: 2.5,
                    ),
                    color: Colors.transparent,
                    boxShadow: _isOnCooldown
                        ? []
                        : [
                            BoxShadow(
                              color: widget.borderColor.withValues(alpha: 0.2),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                  ),
                ),
                // Overflowing image or custom widget
                Positioned(
                  child: Opacity(
                    opacity: _isOnCooldown ? 0.4 : 1.0,
                    child: SizedBox(
                      width: widget.size * widget.imageScale,
                      height: widget.size * widget.imageScale,
                      child: widget.child ?? Image.asset(
                        widget.assetPath!,
                        width: widget.size * widget.imageScale,
                        height: widget.size * widget.imageScale,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                // Cooldown overlay
                if (_isOnCooldown)
                  Container(
                    width: widget.size * 0.75,
                    height: widget.size * 0.75,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.3),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.schedule,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
