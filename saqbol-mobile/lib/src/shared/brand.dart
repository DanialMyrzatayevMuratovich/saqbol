import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'saq_icons.dart';

/// The outline shield in the brand colour.
class SaqLogo extends StatelessWidget {
  const SaqLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(SaqIcons.shield, size: size, color: context.saq.brand, semanticLabel: 'SaqBol');
  }
}

/// The shield and the word «SaqBol» in the brand colour, on onboarding and login.
class SaqWordmark extends StatelessWidget {
  const SaqWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ExcludeSemantics(child: SaqLogo(size: 28)),
        const SizedBox(width: Gap.s),
        Text('SaqBol', style: Theme.of(context).textTheme.verdict.copyWith(color: context.saq.brand)),
      ],
    );
  }
}
