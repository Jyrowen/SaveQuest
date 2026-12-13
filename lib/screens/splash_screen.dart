import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(iconSize: 70),
            SizedBox(height: 22),
            BrandWordmark(fontSize: 30),
            SizedBox(height: 24),
            Text(
              'Small steps, big wins',
              style: TextStyle(
                color: AppColors.muted,
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
