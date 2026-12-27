import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

class PairlyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PairlyAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
  });

  final Widget title;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(61);

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: context.pairlyColors.canvasBackground,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PairlySpacing.lg),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: PairlySpacing.sm),
                ],
                Expanded(child: title),
                if (actions.isNotEmpty) ...[
                  const SizedBox(width: PairlySpacing.sm),
                  ...actions,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
