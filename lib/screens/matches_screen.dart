import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/plan_type.dart';
import '../models/student.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/match_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/report_sheet.dart';
import '../widgets/responsive_center.dart';
import '../widgets/student_card.dart';
import '../widgets/verified_action_guard.dart';
import 'chat_screen.dart';
import 'connections_screen.dart';
import 'user_profile_screen.dart';

/// Responsive Matches screen displaying students on the same vibe in English.
class MatchesScreen extends StatefulWidget {
  const MatchesScreen({
    super.key,
    required this.planType,
    required this.currentUser,
    this.matchService,
    this.chatService,
    this.blockService,
  });

  final PlanType planType;
  final AppUser currentUser;
  final MatchService? matchService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  late final MatchService _matchService;
  late final ChatService _chatService;
  late final BlockService _blockService;
  final Set<String> _sendingStudentIds = <String>{};
  final Set<String> _respondingSenderIds = <String>{};

  List<Student> _matches = const [];
  List<BuddyRequestItem> _incomingRequests = const [];
  bool _isLoading = true;
  bool _girlsOnly = false;
  String? _errorMessage;

  bool get _canShowGirlsOnly =>
      widget.currentUser.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _matchService = widget.matchService ?? const MatchService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _blockService.changes.addListener(_onBlockListChanged);
    _loadMatches();
  }

  @override
  void dispose() {
    _blockService.changes.removeListener(_onBlockListChanged);
    super.dispose();
  }

  void _onBlockListChanged() {
    if (!mounted) return;
    _loadMatches(showSpinner: false);
  }

  Future<void> _loadMatches({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final results = await _matchService.getMatches(
        widget.planType,
        girlsOnly: _girlsOnly,
        currentUserGender: widget.currentUser.gender,
      );
      final incoming = await _matchService.getIncomingRequests();
      if (!mounted) return;
      setState(() {
        _matches = results;
        _incomingRequests = incoming;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.matchesLoadError;
      });
    }
  }

  Future<void> _handleSendRequest(Student student) async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (_matchService.isRequested(student.id)) return;
    setState(() => _sendingStudentIds.add(student.id));
    try {
      await _matchService.sendBuddyRequest(student.id);
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.buddyRequestSentToast(student.name));
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.buddyRequestError,
        ),
        isError: true,
        onRetry: () => _handleSendRequest(student),
      );
    } finally {
      if (mounted) {
        setState(() => _sendingStudentIds.remove(student.id));
      }
    }
  }

  Future<void> _handleRespondRequest(
    BuddyRequestItem item, {
    required bool accept,
  }) async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    setState(() => _respondingSenderIds.add(item.student.id));
    try {
      await _matchService.respondToRequest(item.student.id, accept: accept);
      if (accept) {
        await _chatService.startConversationWith(item.student);
      }
      if (!mounted) return;
      setState(() {
        _incomingRequests = _incomingRequests
            .where((r) => r.student.id != item.student.id)
            .toList();
      });
      showAppSnackBar(
        context,
        accept
            ? AppStrings.buddyAcceptedToast(item.student.name)
            : AppStrings.buddyDeclinedToast(item.student.name),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.buddyRespondError,
        ),
        isError: true,
        onRetry: () => _handleRespondRequest(item, accept: accept),
      );
    } finally {
      if (mounted) {
        setState(() => _respondingSenderIds.remove(item.student.id));
      }
    }
  }

  Future<void> _handleOpenMessage(Student student) async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    try {
      final conversation = await _chatService.startConversationWith(student);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversation: conversation,
            chatService: _chatService,
            blockService: _blockService,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.chatStartError,
        ),
        isError: true,
        onRetry: () => _handleOpenMessage(student),
      );
    }
  }

  Future<void> _handleReport(Student student) async {
    final reason = await showReportReasonSheet(
      context,
      targetLabel: student.name,
    );
    if (!mounted || reason == null) return;
    try {
      await const SocialService().reportUser(student.id, reason);
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.reportStudentToast(student.name));
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not submit report right now.',
        ),
        isError: true,
      );
    }
  }

  Future<void> _handleBlock(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text(AppStrings.blockStudentTitle(student.name)),
        content: const Text(AppStrings.blockStudentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: context.primaryText),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.blockMenuItem),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _blockService.blockUser(student);
      await _chatService.removeConversationByStudentId(student.id);
      if (!mounted) return;

      setState(() {
        _matches = _matches.where((s) => s.id != student.id).toList();
      });
      showAppSnackBar(context, AppStrings.studentBlockedToast(student.name));
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.blockError,
        isError: true,
        onRetry: () => _handleBlock(student),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final countSuffix = _isLoading
        ? ''
        : ' • ${AppStrings.studentCount(_matches.length)}';

    return LiquidScaffold(
      appBar: liquidAppBar(
        context,
        title: const Text(AppStrings.matchesTitle),
        actions: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: AppStrings.connectionsTitle,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ConnectionsScreen(
                    currentUser: widget.currentUser,
                    matchService: _matchService,
                    chatService: _chatService,
                    blockService: _blockService,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.people_alt_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 960,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppStrings.matchesHeadline,
                style: textTheme.headlineMedium,
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    widget.planType.icon,
                    size: 16,
                    color: context.accentColor,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      AppStrings.matchesSubtitle(
                        widget.planType.label,
                        countSuffix,
                      ),
                      style: textTheme.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 50.ms, duration: 300.ms),
              if (_canShowGirlsOnly) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _girlsOnly
                        ? context.chipTintBg
                        : context.surfaceColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    border: Border.all(
                      color: context.borderColor.withValues(alpha: 0.75),
                    ),
                    boxShadow: context.adaptiveShadow,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        color: context.chipTintFg,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.girlsOnlyMode,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      Switch(
                        value: _girlsOnly,
                        activeThumbColor: context.accentColor,
                        activeTrackColor: context.accentColor.withValues(
                          alpha: 0.35,
                        ),
                        onChanged: _isLoading
                            ? null
                            : (value) {
                                setState(() => _girlsOnly = value);
                                _loadMatches();
                              },
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
              ],
              if (_incomingRequests.isNotEmpty) ...[
                const SizedBox(height: 12),
                _IncomingRequestsStrip(
                  requests: _incomingRequests,
                  respondingIds: _respondingSenderIds,
                  onRespond: _handleRespondRequest,
                ),
              ],
              const SizedBox(height: 14),
              Expanded(child: _buildGrid(textTheme)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.chipTintBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      AppStrings.keepItRespectful,
                      style: textTheme.bodySmall?.copyWith(
                        color: context.chipTintFg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(TextTheme textTheme) {
    final width = MediaQuery.sizeOf(context).width;
    final useList = width < Breakpoints.tablet;
    final columns = width >= Breakpoints.desktop ? 3 : 2;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final gridExtent = 228.0 + (textScale - 1.0).clamp(0.0, 0.8) * 90.0;

    if (_isLoading) {
      if (useList) {
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => SkeletonBox(
            height: 164,
            borderRadius: BorderRadius.circular(AppTheme.radiusBento),
          ),
        );
      }
      return GridView.builder(
        padding: const EdgeInsets.only(bottom: 12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: gridExtent,
        ),
        itemCount: 4,
        itemBuilder: (_, _) => SkeletonBox(
          height: gridExtent,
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
            Text(
              _errorMessage!,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            InkButton(
              label: AppStrings.retry,
              expand: false,
              onPressed: _loadMatches,
            ),
          ],
        ),
      );
    }

    if (_matches.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Mascot(mood: MascotMood.sleepy, size: 74),
            const SizedBox(height: 14),
            Text(
              AppStrings.matchesEmpty,
              style: textTheme.bodyLarge?.copyWith(
                color: context.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    Widget buildStudentCard(int index) {
      final student = _matches[index];
      return StudentCard(
            student: student,
            isSending: _sendingStudentIds.contains(student.id),
            isRequested: _matchService.isRequested(student.id),
            requestStatus: _matchService.requestStatus(student.id),
            isLockedByVerification: !widget.currentUser.isApproved,
            onRequestTap: () => _handleSendRequest(student),
            onMessageTap: () => _handleOpenMessage(student),
            onReportTap: () => _handleReport(student),
            onBlockTap: () => _handleBlock(student),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => UserProfileScreen(
                    userId: student.id,
                    currentUser: widget.currentUser,
                    matchService: _matchService,
                    chatService: _chatService,
                    blockService: _blockService,
                  ),
                ),
              );
            },
          )
          .animate()
          .fadeIn(delay: (45 * index).ms, duration: 280.ms)
          .slideY(begin: 0.05, end: 0, duration: 280.ms);
    }

    if (useList) {
      return RefreshIndicator(
        onRefresh: () => _loadMatches(showSpinner: false),
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: _matches.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) => buildStudentCard(index),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: gridExtent,
      ),
      itemCount: _matches.length,
      itemBuilder: (context, index) => buildStudentCard(index),
    );
  }
}

class _IncomingRequestsStrip extends StatelessWidget {
  const _IncomingRequestsStrip({
    required this.requests,
    required this.respondingIds,
    required this.onRespond,
  });

  final List<BuddyRequestItem> requests;
  final Set<String> respondingIds;
  final void Function(BuddyRequestItem item, {required bool accept}) onRespond;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scaleExtra = (MediaQuery.textScalerOf(context).scale(1.0) - 1.0)
        .clamp(0.0, 0.8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.incomingRequestsTitle, style: textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 92 + scaleExtra * 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = requests[index];
              final busy = respondingIds.contains(item.student.id);
              return SizedBox(
                width: 280,
                child: BentoTile(
                  tone: CandyTone.lavender,
                  radius: AppTheme.radiusLarge,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      AvatarBadge(
                        emoji: item.student.emojiAvatar,
                        avatarUrl: item.student.avatarUrl,
                        size: 40,
                        emojiSize: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.student.name,
                              style: textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              item.student.college,
                              style: textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        tooltip: AppStrings.declineButton,
                        onPressed: busy
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                onRespond(item, accept: false);
                              },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.error,
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        tooltip: AppStrings.acceptButton,
                        onPressed: busy
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                onRespond(item, accept: true);
                              },
                        icon: const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
