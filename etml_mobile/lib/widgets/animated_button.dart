import 'package:flutter/material.dart';

import '../core/theme.dart';

class AnimatedButton extends StatefulWidget {
  const AnimatedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.enabled = true,
  });

  final String label;
  final IconData? icon;
  final bool loading;
  final bool enabled;
  final Future<void> Function()? onPressed;

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active =
        widget.enabled && !widget.loading && widget.onPressed != null;

    return Semantics(
      button: true,
      enabled: active,
      label: widget.loading ? '${widget.label}, in progress' : null,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: active || widget.loading ? 1 : 0.52,
          duration: const Duration(milliseconds: 180),
          child: Container(
            height: 58,
            decoration: BoxDecoration(
              color: EtmlColors.accent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                focusColor: Colors.black26,
                onTap: active ? () => widget.onPressed?.call() : null,
                onHighlightChanged: (value) => setState(() => _pressed = value),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: widget.loading
                        ? const SizedBox.square(
                            key: ValueKey('loader'),
                            dimension: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.6,
                              color: EtmlColors.onAccent,
                            ),
                          )
                        : Row(
                            key: const ValueKey('label'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (widget.icon != null) ...[
                                Icon(
                                  widget.icon,
                                  color: EtmlColors.onAccent,
                                  size: 21,
                                ),
                                const SizedBox(width: 9),
                              ],
                              Text(
                                widget.label,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(color: EtmlColors.onAccent),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
