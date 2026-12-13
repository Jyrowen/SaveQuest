import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.iconSize = 68});

  final double iconSize;

  @override
  Widget build(BuildContext context) => Icon(
    Icons.savings_rounded,
    size: iconSize,
    color: AppColors.goldDark,
    semanticLabel: 'SaveQuest piggy bank',
  );
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 27});

  final double fontSize;

  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
      style: TextStyle(
        fontFamily: 'sans-serif',
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
      ),
      children: const [
        TextSpan(text: 'Save', style: TextStyle(color: AppColors.ink)),
        TextSpan(text: 'Quest', style: TextStyle(color: AppColors.goldDark)),
      ],
    ),
  );
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      BrandMark(iconSize: compact ? 54 : 68),
      const SizedBox(height: 8),
      BrandWordmark(fontSize: compact ? 24 : 28),
    ],
  );
}
