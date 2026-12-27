import 'package:flutter/material.dart';

import '../../../theme/theme_tokens.dart';

class PairlyGenderSelector extends StatelessWidget {
  const PairlyGenderSelector({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
  });

  final List<String> options;
  final String selectedValue;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Gender', style: context.textTheme.labelMedium),
        const SizedBox(height: PairlySpacing.xs),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: PairlySpacing.sm),
              Expanded(
                child: Builder(
                  builder: (_) {
                    final option = options[i];
                    final selected = option == selectedValue;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: option,
                      child: InkWell(
                        onTap: () => onSelected(option),
                        borderRadius: PairlyRadius.standardAll,
                        child: AnimatedContainer(
                          duration: PairlyMotion.stateChange,
                          constraints: const BoxConstraints(
                            minHeight: PairlySpacing.minTouchTarget,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? scheme.primaryContainer
                                : scheme.surface,
                            borderRadius: PairlyRadius.standardAll,
                            border: Border.all(
                              color: selected
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            option,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
