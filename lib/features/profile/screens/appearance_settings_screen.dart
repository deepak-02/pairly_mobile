import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/theme_cubit.dart';
import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_app_bar.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});

  static const List<_ThemeOption> _options = [
    _ThemeOption(
      mode: ThemeMode.system,
      title: 'System',
      subtitle: 'Match your Android device setting',
      icon: Icons.brightness_auto_outlined,
    ),
    _ThemeOption(
      mode: ThemeMode.light,
      title: 'Light',
      subtitle: 'Warm off-white canvas with deep rose accents',
      icon: Icons.light_mode_outlined,
    ),
    _ThemeOption(
      mode: ThemeMode.dark,
      title: 'Dark',
      subtitle: 'Layered plum-charcoal surfaces',
      icon: Icons.dark_mode_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final currentMode = context.watch<ThemeCubit>().state;

    return Scaffold(
      appBar: PairlyAppBar(
        leading: IconButton(
          tooltip: 'Back to Profile',
          icon: const Icon(Icons.arrow_back, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Appearance', style: context.textTheme.headlineMedium),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(PairlySpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose how Pairly looks. Your selection is saved across sessions.',
                style: context.textTheme.bodyMedium,
              ),
              const SizedBox(height: PairlySpacing.lg),
              Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: PairlyRadius.xlAll,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < _options.length; i++) ...[
                      if (i > 0)
                        Divider(color: scheme.outlineVariant, height: 1),
                      _ThemeOptionTile(
                        option: _options[i],
                        selected: currentMode == _options[i].mode,
                        onTap: () => context.read<ThemeCubit>().setThemeMode(
                          _options[i].mode,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeOption {
  const _ThemeOption({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final ThemeMode mode;
  final String title;
  final String subtitle;
  final IconData icon;
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _ThemeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: '${option.title}. ${option.subtitle}',
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          color: selected
              ? scheme.primaryContainer.withValues(alpha: 0.35)
              : Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: PairlySpacing.lg,
            vertical: 12,
          ),
          child: Row(
            children: [
              Icon(
                option.icon,
                size: 22,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: PairlySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(option.title, style: context.textTheme.titleMedium),
                    Text(option.subtitle, style: context.textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: PairlySpacing.sm),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 22,
                color: selected ? scheme.primary : scheme.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
