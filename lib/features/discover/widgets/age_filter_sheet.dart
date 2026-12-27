import 'package:flutter/material.dart';
import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_button.dart';
import '../bloc/discover_bloc.dart';

class AgeRangeResult {
  const AgeRangeResult({
    required this.minAge,
    required this.maxAge,
    this.reset = false,
  });

  final int minAge;
  final int maxAge;
  final bool reset;
}

class AgeFilterBottomSheet extends StatefulWidget {
  const AgeFilterBottomSheet({super.key, required this.state});

  final DiscoverLoaded state;

  @override
  State<AgeFilterBottomSheet> createState() => _AgeFilterBottomSheetState();
}

class _AgeFilterBottomSheetState extends State<AgeFilterBottomSheet> {
  late final TextEditingController _minController = TextEditingController(
    text: '${widget.state.minAge}',
  );
  late final TextEditingController _maxController = TextEditingController(
    text: '${widget.state.maxAge}',
  );

  int get _previewMin =>
      (int.tryParse(_minController.text) ?? 18).clamp(18, 99);
  int get _previewMax =>
      (int.tryParse(_maxController.text) ?? 99).clamp(_previewMin, 99);

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _apply() => Navigator.of(
    context,
  ).pop(AgeRangeResult(minAge: _previewMin, maxAge: _previewMax));

  Widget _ageField(String label, TextEditingController controller) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.textTheme.labelMedium),
          const SizedBox(height: PairlySpacing.xs),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            style: context.textTheme.bodyLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final matchCount = widget.state.countMatchingRange(
      _previewMin,
      _previewMax,
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        PairlySpacing.xl,
        PairlySpacing.xs,
        PairlySpacing.xl,
        PairlySpacing.section + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filter by age',
                        style: context.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: PairlySpacing.xs),
                      Text(
                        'Discover adults within your preferred age range (18+).',
                        style: context.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close filter',
                  icon: const Icon(Icons.close, size: 22),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: PairlySpacing.lg),
            Row(
              children: [
                _ageField('Minimum age', _minController),
                const SizedBox(height: PairlySpacing.md),
                _ageField('Maximum age', _maxController),
              ],
            ),
            if (matchCount == 0) ...[
              const SizedBox(height: PairlySpacing.lg),
              Container(
                padding: const EdgeInsets.all(PairlySpacing.md),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: PairlyRadius.lgAll,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.filter_alt_off_outlined,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: PairlySpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No profiles match $_previewMin–$_previewMax right now',
                            style: context.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Widen your age range or reset filters to see everyone.',
                            style: context.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: PairlySpacing.lg),
            Row(
              children: [
                Expanded(
                  child: PairlyButton(
                    label: 'Reset',
                    variant: PairlyButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(
                      const AgeRangeResult(minAge: 18, maxAge: 99, reset: true),
                    ),
                  ),
                ),
                const SizedBox(width: PairlySpacing.md),
                Expanded(
                  child: PairlyButton(label: 'Apply', onPressed: _apply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
