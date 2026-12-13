import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/quest_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final account = controller.account!;
    final unlocked = account.records.unlockedAchievementIds.toSet();
    final history = [...account.records.xpHistory]
      ..sort((left, right) {
        final leftDate = DateTime.tryParse(left['earnedAt'] as String? ?? '');
        final rightDate = DateTime.tryParse(right['earnedAt'] as String? ?? '');
        return (rightDate ?? DateTime(0)).compareTo(leftDate ?? DateTime(0));
      });

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LevelCard(
                totalXp: controller.totalXp,
                level: controller.currentLevel,
                levelProgress: controller.levelProgressXp,
              ),
              const SizedBox(height: 24),
              Text(
                'Achievements',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.98,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: AchievementDefinition.all.map((achievement) {
                  final isUnlocked = unlocked.contains(achievement.key);
                  return _AchievementTile(
                    achievement: achievement,
                    isUnlocked: isUnlocked,
                    onTap: () => showAchievementDetails(
                      context,
                      achievement,
                      isUnlocked: isUnlocked,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text('XP history', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (history.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Complete quests to build your XP history.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                )
              else
                ...history.map(
                  (entry) => _XpHistoryRow(
                    description: entry['description'] as String? ??
                        'Completed quest',
                    xp: entry['xp'] is int ? entry['xp']! as int : 0,
                    earnedAt: DateTime.tryParse(
                      entry['earnedAt'] as String? ?? '',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.totalXp,
    required this.level,
    required this.levelProgress,
  });

  final int totalXp;
  final int level;
  final int levelProgress;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Total XP earned',
          style: TextStyle(
            color: AppColors.muted,
            fontFamily: 'monospace',
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text('$totalXp XP', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Text(
          'Level $level',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          '$levelProgress / 100 XP',
          style: const TextStyle(
            color: AppColors.muted,
            fontFamily: 'monospace',
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: levelProgress / 100,
            minHeight: 8,
            backgroundColor: AppColors.track,
            color: AppColors.gold,
          ),
        ),
      ],
    ),
  );
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.achievement,
    required this.isUnlocked,
    required this.onTap,
  });

  final AchievementDefinition achievement;
  final bool isUnlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.paper,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isUnlocked ? Icons.star_outline_rounded : Icons.lock_outline,
              color: isUnlocked ? AppColors.goldDark : AppColors.muted,
              size: 22,
            ),
            const SizedBox(height: 10),
            Text(
              achievement.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
            if (!isUnlocked) ...[
              const SizedBox(height: 3),
              const Text(
                'Locked',
                style: TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _XpHistoryRow extends StatelessWidget {
  const _XpHistoryRow({
    required this.description,
    required this.xp,
    required this.earnedAt,
  });

  final String description;
  final int xp;
  final DateTime? earnedAt;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (earnedAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  formatDate(earnedAt!),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          '+$xp XP',
          style: const TextStyle(
            color: AppColors.ink,
            fontFamily: 'monospace',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

Future<void> showAchievementDetails(
  BuildContext context,
  AchievementDefinition achievement, {
  required bool isUnlocked,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Dismiss achievement details',
  barrierColor: Colors.black.withValues(alpha: 0.12),
  pageBuilder: (dialogContext, _, _) => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          onTap: () => Navigator.of(dialogContext).pop(),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          top: false,
          child: FractionallySizedBox(
            heightFactor: 0.62,
            widthFactor: 1,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: Material(
                color: AppColors.cream,
                child: _AchievementDetails(
                  achievement: achievement,
                  isUnlocked: isUnlocked,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
);

class _AchievementDetails extends StatelessWidget {
  const _AchievementDetails({
    required this.achievement,
    required this.isUnlocked,
  });

  final AchievementDefinition achievement;
  final bool isUnlocked;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
    child: Column(
      children: [
        const SizedBox(
          width: 40,
          height: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.all(Radius.circular(3)),
            ),
          ),
        ),
        const Spacer(),
        Icon(
          isUnlocked ? Icons.star_outline_rounded : Icons.lock_outline,
          size: 38,
          color: isUnlocked ? AppColors.goldDark : AppColors.muted,
        ),
        const SizedBox(height: 14),
        Text(
          isUnlocked ? 'UNLOCKED' : 'LOCKED',
          style: const TextStyle(
            color: AppColors.muted,
            fontFamily: 'monospace',
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          achievement.title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Text(
          achievement.description,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How to unlock',
                style: TextStyle(
                  color: AppColors.muted,
                  fontFamily: 'monospace',
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              Text(achievement.unlockRequirement),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back to Rewards'),
          ),
        ),
      ],
    ),
  );
}
