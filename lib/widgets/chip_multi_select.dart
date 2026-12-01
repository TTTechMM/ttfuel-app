import 'package:flutter/material.dart';

import '../features/options/options_data.dart';

/// Chooses any number of [options]: a label, inline filter chips (one per
/// option, wrapping across lines), and the API's [errorText] beneath.
class ChipMultiSelect extends StatelessWidget {
  const ChipMultiSelect({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final List<PickerOption> options;

  /// The ids of the chosen options.
  final Set<int> selected;

  /// Called with the new set of chosen ids.
  final ValueChanged<Set<int>> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final option in options)
              FilterChip(
                label: Text(option.name),
                selected: selected.contains(option.id),
                onSelected: (on) => onChanged(
                  on
                      ? {...selected, option.id}
                      : ({...selected}..remove(option.id)),
                ),
              ),
          ],
        ),
        if (errorText case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
