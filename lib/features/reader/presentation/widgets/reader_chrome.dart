import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/reading_mode.dart';

/// Icon for a reading direction.
IconData iconForReadingMode(ReadingMode mode) {
  return switch (mode) {
    ReadingMode.leftToRight => Icons.arrow_forward_rounded,
    ReadingMode.rightToLeft => Icons.arrow_back_rounded,
    ReadingMode.vertical => Icons.swap_vert_rounded,
  };
}

/// Fades a reader bar in and out and ignores taps while it is hidden.
class ChromeVisibility extends StatelessWidget {
  const ChromeVisibility({required this.visible, required this.child, super.key});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 160),
        child: child,
      ),
    );
  }
}

/// Translucent top bar shown over a reader page while the menu is open.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    required this.title,
    required this.onBack,
    this.showBack = true,
    this.subtitle,
    this.mode,
    this.onCycleMode,
    this.actions = const <Widget>[],
    super.key,
  });

  final String title;
  final String? subtitle;
  final ReadingMode? mode;
  final VoidCallback onBack;

  /// False inside parallel reading, where this pane has no back step.
  final bool showBack;
  final VoidCallback? onCycleMode;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final ReadingMode? currentMode = mode;
    return Material(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              if (showBack)
                IconButton(color: Colors.white, tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: onBack),
              Expanded(child: _TitleBlock(title: title, subtitle: subtitle)),
              ...actions,
              if (currentMode != null && onCycleMode != null)
                IconButton(
                  key: const Key('reader_mode_button'),
                  color: Colors.white,
                  tooltip: 'Reading direction: ${currentMode.label}',
                  icon: Icon(iconForReadingMode(currentMode)),
                  onPressed: onCycleMode,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
      ],
    );
  }
}

/// Translucent bottom bar with a position slider and previous/next buttons.
class ReaderBottomBar extends StatelessWidget {
  const ReaderBottomBar({
    required this.value,
    required this.max,
    required this.onChanged,
    this.onPrevious,
    this.onNext,
    this.previousTooltip = 'Previous page',
    this.nextTooltip = 'Next page',
    super.key,
  });

  final double value;
  final double max;
  final ValueChanged<double> onChanged;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final String previousTooltip;
  final String nextTooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              IconButton(
                color: Colors.white,
                tooltip: previousTooltip,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: onPrevious,
              ),
              Expanded(child: _PositionSlider(value: value, max: max, onChanged: onChanged)),
              IconButton(
                color: Colors.white,
                tooltip: nextTooltip,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PositionSlider extends StatelessWidget {
  const _PositionSlider({required this.value, required this.max, required this.onChanged});

  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final double safeMax = max <= 0 ? 1 : max;
    final double safeValue = value.clamp(0, safeMax);
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: Colors.white,
        inactiveTrackColor: Colors.white30,
        thumbColor: Colors.white,
        overlayColor: Colors.white24,
      ),
      child: Slider(
        value: safeValue,
        max: safeMax,
        divisions: max > 0 ? max.round() : null,
        label: '${safeValue.round() + 1}',
        onChanged: max > 0 ? onChanged : null,
      ),
    );
  }
}

/// Small faded page counter shown at the bottom while the menu is hidden.
class FadedPageCounter extends StatelessWidget {
  const FadedPageCounter({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ),
      ),
    );
  }
}
