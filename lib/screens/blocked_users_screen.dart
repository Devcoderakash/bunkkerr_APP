import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/plan_type.dart';
import '../models/student.dart';
import '../services/block_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';

/// Lists blocked students or displays a clean shield-lock empty state in English.
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key, this.blockService});

  final BlockService? blockService;

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  late final BlockService _blockService;
  List<Student> _blocked = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _blockService = widget.blockService ?? const BlockService();
    _loadBlockedUsers();
  }

  Future<void> _loadBlockedUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await _blockService.getBlockedUsers();
      if (!mounted) return;
      setState(() {
        _blocked = list;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.blockedUsersLoadError;
      });
    }
  }

  Future<void> _handleUnblock(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text(AppStrings.unblockTitle(student.name)),
        content: const Text(AppStrings.unblockBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: context.primaryText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.unblockButton),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await _blockService.unblockUser(student.id);
      if (!mounted) return;
      setState(() {
        _blocked = _blocked.where((s) => s.id != student.id).toList();
      });
      showAppSnackBar(context, AppStrings.unblockedToast(student.name));
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.unblockError,
        isError: true,
        onRetry: () => _handleUnblock(student),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: const Text(AppStrings.blockedUsersTitle),
        backgroundColor: context.bgColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 680,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: _buildBody(textTheme),
        ),
      ),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_isLoading) {
      return ListView.separated(
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => SkeletonBox(
          height: 80,
          borderRadius: BorderRadius.circular(AppTheme.radiusBento),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Mascot(mood: MascotMood.sleepy, size: 70),
            const SizedBox(height: 14),
            Text(_errorMessage!, style: textTheme.bodyLarge),
            const SizedBox(height: 12),
            InkButton(
              label: AppStrings.retry,
              expand: false,
              onPressed: _loadBlockedUsers,
            ),
          ],
        ),
      );
    }

    if (_blocked.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Mascot(mood: MascotMood.happy, size: 88),
            const SizedBox(height: 20),
            Text(
              AppStrings.noBlockedUsersTitle,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.noBlockedUsersSubtitle,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: _blocked.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final student = _blocked[index];
        final colors = student.planType.gradientColors;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(
              color: context.borderColor.withValues(alpha: 0.7),
            ),
            boxShadow: context.adaptiveShadow,
          ),
          child: Row(
            children: [
              Semantics(
                label: '${student.name} avatar',
                child: AvatarBadge(
                  emoji: student.emojiAvatar,
                  avatarUrl: student.avatarUrl,
                  size: 48,
                  emojiSize: 24,
                  borderRadius: BorderRadius.circular(16),
                  backgroundColor: colors.first.withValues(alpha: 0.16),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${student.college} • ${AppStrings.formatAcademicYear(student.year)}',
                      style: textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.accentColor,
                  side: BorderSide(color: context.accentColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                ),
                onPressed: () => _handleUnblock(student),
                child: const Text(AppStrings.unblockButton),
              ),
            ],
          ),
        ).animate().fadeIn(delay: (50 * index).ms, duration: 250.ms);
      },
    );
  }
}
