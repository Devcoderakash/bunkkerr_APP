import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/vibe.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Compact Candy Bento + Glass strip for setting, updating, or clearing current campus vibe.
class CurrentVibeCard extends StatelessWidget {
  const CurrentVibeCard({
    super.key,
    required this.activeVibe,
    required this.isUpdating,
    required this.onSelectVibe,
    required this.onClearVibe,
  });

  final UserVibe? activeVibe;
  final bool isUpdating;
  final ValueChanged<StudentVibeType> onSelectVibe;
  final VoidCallback onClearVibe;

  String _relativeUpdated(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final active = activeVibe;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(AppTheme.radiusBento),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('✨', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      active == null ? 'Your current vibe' : 'Active vibe',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      active == null
                          ? 'Pick how you are feeling right now — update or clear anytime'
                          : '${active.vibe.emoji} ${active.vibe.label} • ${_relativeUpdated(active.updatedAt)}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (active != null)
                TextButton(
                  onPressed: isUpdating ? null : onClearVibe,
                  child: const Text('Clear'),
                ),
            ],
          ),
          if (active?.note?.isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text(
              '“${active!.note}”',
              style: textTheme.bodySmall?.copyWith(
                color: context.primaryText,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final vibe in StudentVibeType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: PillChip(
                      label: vibe.label,
                      emoji: vibe.emoji,
                      tone: vibe.tone,
                      isSelected: active?.vibe == vibe,
                      onTap: () {
                        if (isUpdating) return;
                        HapticFeedback.selectionClick();
                        onSelectVibe(vibe);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
