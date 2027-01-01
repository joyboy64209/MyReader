import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Opens the reading appearance controls from inside the reader.
Future<void> showReaderSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext context) => const ReaderSettingsSheet(),
  );
}

/// Font, layout and color controls for the ebook reader.
class ReaderSettingsSheet extends ConsumerWidget {
  const ReaderSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: _controls(context, settings, notifier),
      ),
    );
  }

  Widget _controls(BuildContext context, AppSettings settings, SettingsNotifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reading appearance', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _FontRow(settings: settings, onChanged: notifier.setReaderFont),
        _PaletteRow(settings: settings, onChanged: notifier.setReaderPalette),
        _SizeSlider(label: 'Font size', value: settings.fontSize, min: 12, max: 32, onChanged: notifier.setFontSize),
        _SizeSlider(label: 'Line height', value: settings.lineHeight, min: 1.2, max: 2.2, onChanged: notifier.setLineHeight),
      ],
    );
  }
}

class _FontRow extends StatelessWidget {
  const _FontRow({required this.settings, required this.onChanged});

  final AppSettings settings;
  final ValueChanged<ReaderFont> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final ReaderFont font in ReaderFont.values)
          ChoiceChip(
            label: Text(font.label),
            selected: settings.readerFont == font,
            onSelected: (_) => onChanged(font),
          ),
      ],
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({required this.settings, required this.onChanged});

  final AppSettings settings;
  final ValueChanged<ReaderPalette> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final ReaderPalette palette in ReaderPalette.values)
            ChoiceChip(
              label: Text(palette.label),
              selected: settings.readerPalette == palette,
              onSelected: (_) => onChanged(palette),
            ),
        ],
      ),
    );
  }
}

class _SizeSlider extends StatelessWidget {
  const _SizeSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text('$label: ${value.toStringAsFixed(value < 3 ? 2 : 0)}'),
        Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
      ],
    );
  }
}
