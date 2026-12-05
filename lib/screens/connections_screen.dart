import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/student.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/match_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/glass_container.dart';
import '../widgets/responsive_center.dart';
import 'chat_screen.dart';

enum _ConnectionFilter { all, buddies, incoming, sent }

/// Dedicated screen to view accepted buddies, incoming requests, and sent requests.
class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({
    super.key,
    this.currentUser,
    this.matchService,
    this.chatService,
    this.blockService,
  });

  final AppUser? currentUser;
  final MatchService? matchService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  late final MatchService _matchService;
  late final ChatService _chatService;
  late final BlockService _blockService;

  final Set<String> _busyIds = <String>{};
  List<ConnectionEntry> _connections = const [];
  _ConnectionFilter _filter = _ConnectionFilter.all;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _matchService = widget.matchService ?? const MatchService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _matchService.changes.addListener(_onServiceChanged);
    _blockService.changes.addListener(_onServiceChanged);
    _loadConnections();
  }

  @override
  void dispose() {
    _matchService.changes.removeListener(_onServiceChanged);
    _blockService.changes.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted) return;
    _loadConnections(showSpinner: false);
  }

  Future<void> _loadConnections({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final items = await _matchService.getConnections();
      if (!mounted) return;
      setState(() {
        _connections = items;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.connectionsLoadError;
      });
    }
  }

  List<ConnectionEntry> get _filteredConnections {
    return switch (_filter) {
      _ConnectionFilter.all => _connections,
      _ConnectionFilter.buddies =>
        _connections.where((e) => e.isConnected).toList(),
      _ConnectionFilter.incoming =>
        _connections.where((e) => e.isIncomingPending).toList(),
      _ConnectionFilter.sent =>
        _connections.where((e) => e.isOutgoingPending).toList(),
    };
  }

  int _countFor(_ConnectionFilter filter) {
    return switch (filter) {
      _ConnectionFilter.all => _connections.length,
      _ConnectionFilter.buddies =>
        _connections.where((e) => e.isConnected).length,
      _ConnectionFilter.incoming =>
        _connections.where((e) => e.isIncomingPending).length,
      _ConnectionFilter.sent =>
        _connections.where((e) => e.isOutgoingPending).length,
    };
  }

  Future<void> _openChat(Student student) async {
    if (_busyIds.contains(student.id)) return;
    setState(() => _busyIds.add(student.id));
    try {
      final conv = await _chatService.startConversationWith(student);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversation: conv,
            chatService: _chatService,
            blockService: _blockService,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.chatStartError, isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(student.id));
      }
    }
  }

  Future<void> _respond(ConnectionEntry entry, {required bool accept}) async {
    if (_busyIds.contains(entry.student.id)) return;
    setState(() => _busyIds.add(entry.student.id));
    try {
      await _matchService.respondToRequest(entry.student.id, accept: accept);
      await _loadConnections(showSpinner: false);
      if (!mounted) return;
      showAppSnackBar(
        context,
        accept
            ? AppStrings.buddyAcceptedToast(entry.student.name)
            : AppStrings.buddyDeclinedToast(entry.student.name),
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.buddyRespondError, isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(entry.student.id));
      }
    }
  }

  Future<void> _cancelOrRemove(ConnectionEntry entry) async {
    if (entry.isConnected) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          ),
          title: Text(
            AppStrings.removeConnectionTitle,
            style: TextStyle(color: context.primaryText),
          ),
          content: Text(
            AppStrings.removeConnectionBody,
            style: TextStyle(color: context.secondaryText),
          ),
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
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text(AppStrings.removeConnectionButton),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    if (_busyIds.contains(entry.student.id)) return;
    setState(() => _busyIds.add(entry.student.id));
    try {
      await _matchService.removeConnection(entry.student.id);
      await _loadConnections(showSpinner: false);
      if (!mounted) return;
      showAppSnackBar(
        context,
        entry.isConnected
            ? AppStrings.connectionRemovedToast(entry.student.name)
            : 'Cancelled request to ${entry.student.name}',
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.buddyRespondError, isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(entry.student.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visible = _filteredConnections;
    final buddiesCount = _countFor(_ConnectionFilter.buddies);
    final incomingCount = _countFor(_ConnectionFilter.incoming);
    final sentCount = _countFor(_ConnectionFilter.sent);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: context.primaryText,
        elevation: 0,
        title: const Text(AppStrings.connectionsTitle),
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.connectionsSubtitle,
                        style: textTheme.bodyMedium?.copyWith(
                          color: context.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 14),
                      GlassContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        blurSigma: 16,
                        tintOpacity: 0.84,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusLarge,
                        ),
                        child: Row(
                          children: [
                            _ConnectionSummaryStat(
                              emoji: '🤝',
                              value: '$buddiesCount',
                              label: AppStrings.connectedTab,
                              accentColors: const [
                                Color(0xFF10B981),
                                Color(0xFF0EA5A4),
                              ],
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.buddies,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ConnectionSummaryStat(
                              emoji: '💌',
                              value: '$incomingCount',
                              label: AppStrings.incomingTab,
                              accentColors: const [
                                Color(0xFF6842F5),
                                Color(0xFF8463FF),
                              ],
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.incoming,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ConnectionSummaryStat(
                              emoji: '⏳',
                              value: '$sentCount',
                              label: AppStrings.sentTab,
                              accentColors: const [
                                Color(0xFFF59E0B),
                                Color(0xFF7C3AED),
                              ],
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.sent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChipPill(
                              label:
                                  'All (${_countFor(_ConnectionFilter.all)})',
                              selected: _filter == _ConnectionFilter.all,
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.all,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _FilterChipPill(
                              label:
                                  '${AppStrings.connectedTab} ($buddiesCount)',
                              selected: _filter == _ConnectionFilter.buddies,
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.buddies,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _FilterChipPill(
                              label:
                                  '${AppStrings.incomingTab} ($incomingCount)',
                              selected: _filter == _ConnectionFilter.incoming,
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.incoming,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _FilterChipPill(
                              label: '${AppStrings.sentTab} ($sentCount)',
                              selected: _filter == _ConnectionFilter.sent,
                              onTap: () => setState(
                                () => _filter = _ConnectionFilter.sent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
                          itemCount: 4,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, _) => SkeletonBox(
                            height: 120,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusBento,
                            ),
                          ),
                        )
                      : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _errorMessage!,
                                  style: textTheme.titleMedium,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: _loadConnections,
                                  child: const Text(AppStrings.retry),
                                ),
                              ],
                            ),
                          ),
                        )
                      : visible.isEmpty
                      ? _buildEmptyState(context)
                      : RefreshIndicator(
                          color: context.accentColor,
                          backgroundColor: context.surfaceColor,
                          onRefresh: () => _loadConnections(showSpinner: false),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final entry = visible[index];
                              return _ConnectionCard(
                                entry: entry,
                                isBusy: _busyIds.contains(entry.student.id),
                                onMessage: () => _openChat(entry.student),
                                onAccept: () => _respond(entry, accept: true),
                                onDecline: () => _respond(entry, accept: false),
                                onRemoveOrCancel: () => _cancelOrRemove(entry),
                              ).animate().fadeIn(
                                delay: (index * 35).ms,
                                duration: 240.ms,
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (emoji, title, subtitle) = switch (_filter) {
      _ConnectionFilter.all || _ConnectionFilter.buddies => (
        '🫂',
        AppStrings.noConnectionsTitle,
        AppStrings.noConnectionsSubtitle,
      ),
      _ConnectionFilter.incoming => (
        '💌',
        AppStrings.noIncomingConnectionsTitle,
        AppStrings.noIncomingConnectionsSubtitle,
      ),
      _ConnectionFilter.sent => (
        '⏳',
        AppStrings.noSentConnectionsTitle,
        AppStrings.noSentConnectionsSubtitle,
      ),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassContainer(
          padding: const EdgeInsets.all(24),
          blurSigma: 16,
          tintOpacity: 0.85,
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Mascot(mood: MascotMood.sleepy, size: 70),
              const SizedBox(height: 14),
              Text(
                title,
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionSummaryStat extends StatelessWidget {
  const _ConnectionSummaryStat({
    required this.emoji,
    required this.value,
    required this.label,
    required this.accentColors,
    required this.onTap,
  });

  final String emoji;
  final String value;
  final String label;
  final List<Color> accentColors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ThreeDEmojiBadge(
                  emoji: emoji,
                  size: 32,
                  emojiSize: 16,
                  colors: accentColors,
                  borderRadius: 10,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        value,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.primaryText,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          color: context.secondaryText,
                          fontSize: 10.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PillChip(label: label, isSelected: selected, onTap: onTap);
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.entry,
    required this.isBusy,
    required this.onMessage,
    required this.onAccept,
    required this.onDecline,
    required this.onRemoveOrCancel,
  });

  final ConnectionEntry entry;
  final bool isBusy;
  final VoidCallback onMessage;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onRemoveOrCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final student = entry.student;

    final (statusLabel, statusBg, statusFg) = entry.isConnected
        ? (
            AppStrings.requestAcceptedStatus,
            context.successTintBg,
            AppColors.success,
          )
        : entry.isIncomingPending
        ? ('Wants to connect', context.chipTintBg, context.chipTintFg)
        : (AppStrings.requestSent, context.peachTintBg, AppColors.accentPeach);

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      blurSigma: 16,
      tintOpacity: 0.86,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      borderColor: context.borderColor.withValues(alpha: 0.9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarBadge(
                emoji: student.emojiAvatar,
                avatarUrl: student.avatarUrl,
                size: 54,
                emojiSize: 26,
                backgroundColor: context.surfaceColor,
                showGradientRing: entry.isConnected,
                ringPadding: 2.5,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            student.name,
                            style: textTheme.titleMedium?.copyWith(
                              color: context.primaryText,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (student.isVerified) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.verified_rounded,
                            color: context.accentColor,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.school_rounded,
                          size: 13,
                          color: context.secondaryText,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${student.college} • ${AppStrings.formatAcademicYear(student.year)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.secondaryText,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusFg.withValues(alpha: 0.25)),
                ),
                child: Text(
                  statusLabel,
                  style: textTheme.bodySmall?.copyWith(
                    color: statusFg,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          if (student.bio.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              student.bio,
              style: textTheme.bodyMedium?.copyWith(
                color: context.primaryText.withValues(alpha: 0.88),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (student.mutualInterests.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: student.mutualInterests
                  .take(3)
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.chipTintBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        tag,
                        style: textTheme.bodySmall?.copyWith(
                          color: context.chipTintFg,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (entry.isIncomingPending) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.primaryText,
                      side: BorderSide(color: context.borderColor),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 17),
                    label: const Text(AppStrings.declineButton),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isBusy ? null : onAccept,
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text(AppStrings.acceptButton),
                  ),
                ),
              ] else ...[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isBusy ? null : onMessage,
                    icon: const Icon(Icons.chat_bubble_rounded, size: 16),
                    label: const Text(AppStrings.messageButton),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: isBusy ? null : onRemoveOrCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: entry.isConnected
                        ? AppColors.error
                        : context.primaryText,
                    side: BorderSide(
                      color: entry.isConnected
                          ? AppColors.error.withValues(alpha: 0.35)
                          : context.borderColor,
                    ),
                  ),
                  child: Text(
                    entry.isConnected
                        ? AppStrings.removeConnectionButton
                        : AppStrings.cancel,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
