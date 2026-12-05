import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/event.dart';
import '../models/event_category.dart';
import '../services/community_service.dart';
import '../services/event_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/event_thumbnail.dart';
import '../widgets/gradient_button.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Detailed view of a single event with hero artwork banner and sticky registration bar.
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({
    super.key,
    required this.event,
    this.eventService,
    this.currentUser,
  });

  final Event event;
  final EventService? eventService;
  final AppUser? currentUser;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late final EventService _eventService;
  final _communityService = const CommunityService();
  late Event _event;
  bool _isMutating = false;

  Future<void> _toggleReminder() async {
    if (widget.currentUser != null &&
        !ensureVerifiedAction(context, widget.currentUser!)) {
      return;
    }
    try {
      final added = await _communityService.toggleEventReminder(
        _event.id,
        _event.dateTime,
      );
      if (!mounted) return;
      setState(() => _event = _event.copyWith(hasReminder: added));
      showAppSnackBar(
        context,
        added
            ? 'Reminder set for ${_event.title}'
            : 'Event reminder removed',
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _eventService = widget.eventService ?? const EventService();
    _event = widget.event;
  }

  bool get _canWrite => widget.currentUser?.isApproved ?? true;

  Future<void> _toggleBookmark() async {
    if (widget.currentUser != null &&
        !ensureVerifiedAction(context, widget.currentUser!)) {
      return;
    }
    HapticFeedback.selectionClick();
    try {
      final updated = await _eventService.toggleSave(_event.id);
      if (!mounted) return;
      setState(() => _event = updated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.bookmarkError,
        ),
        isError: true,
        onRetry: _toggleBookmark,
      );
    }
  }

  Future<void> _handleRegister() async {
    if (widget.currentUser != null &&
        !ensureVerifiedAction(context, widget.currentUser!)) {
      return;
    }
    if (_isMutating) return;
    HapticFeedback.lightImpact();
    setState(() => _isMutating = true);
    try {
      final updated = await _eventService.registerForEvent(_event.id);
      if (!mounted) return;
      setState(() => _event = updated);
      showAppSnackBar(context, AppStrings.registeredToast(_event.title));
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.registrationError,
        ),
        isError: true,
        onRetry: _handleRegister,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _handleCancelRegistration() async {
    if (_isMutating) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: const Text(AppStrings.cancelRegistrationTitle),
        content: Text(AppStrings.cancelRegistrationBody(_event.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppStrings.keepSpotButton,
              style: TextStyle(color: context.primaryText),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.cancelRegistration),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    try {
      final updated = await _eventService.cancelRegistration(_event.id);
      if (!mounted) return;
      setState(() => _event = updated);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.cancelRegistrationError,
        isError: true,
        onRetry: _handleCancelRegistration,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_event);
      },
      child: Scaffold(
        backgroundColor: context.bgColor,
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 236,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          EventThumbnail(
                                category: _event.category,
                                borderRadius: 0,
                                iconSize: 42,
                              )
                              .animate()
                              .fadeIn(duration: 300.ms)
                              .scale(begin: const Offset(0.98, 0.98)),
                          SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: Colors.black.withValues(
                                      alpha: 0.42,
                                    ),
                                    child: BackButton(
                                      color: Colors.white,
                                      onPressed: () =>
                                          Navigator.of(context).pop(_event),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 24,
                                        backgroundColor: Colors.black.withValues(
                                          alpha: 0.42,
                                        ),
                                        child: IconButton(
                                          constraints: const BoxConstraints(
                                            minWidth: 48,
                                            minHeight: 48,
                                          ),
                                          onPressed: _toggleReminder,
                                          tooltip: _event.hasReminder
                                              ? 'Remove reminder'
                                              : 'Remind me',
                                          icon: Icon(
                                            _event.hasReminder
                                                ? Icons.notifications_active_rounded
                                                : Icons.notifications_none_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      CircleAvatar(
                                        radius: 24,
                                        backgroundColor: Colors.black.withValues(
                                          alpha: 0.42,
                                        ),
                                        child: IconButton(
                                          constraints: const BoxConstraints(
                                            minWidth: 48,
                                            minHeight: 48,
                                          ),
                                          onPressed: _toggleBookmark,
                                          tooltip: _event.isSaved
                                              ? AppStrings.removeBookmarkTooltip
                                              : AppStrings.saveEventTooltip,
                                          icon: Icon(
                                            _event.isSaved
                                                ? Icons.bookmark_rounded
                                                : Icons.bookmark_border_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -24),
                      child: ResponsiveCenter(
                        maxWidth: 720,
                        child: Container(
                          decoration: BoxDecoration(
                            color: context.bgColor,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppTheme.radiusXLarge),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _event.title,
                                style: textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _PillBadge(label: _event.category.label),
                                  _PillBadge(
                                    label: _event.isFree
                                        ? AppStrings.freeBadge
                                        : '₹${_event.price}',
                                    textColor: _event.isFree
                                        ? AppColors.success
                                        : context.chipTintFg,
                                    backgroundColor: _event.isFree
                                        ? context.successTintBg
                                        : context.chipTintBg,
                                  ),
                                  if (_event.isGirlsOnly)
                                    const _PillBadge(
                                      label: AppStrings.girlsOnlyTag,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              _InfoRow(
                                icon: Icons.schedule_rounded,
                                text: formatEventDateTime(_event.dateTime),
                              ),
                              _InfoRow(
                                icon: _event.isOnline
                                    ? Icons.videocam_outlined
                                    : Icons.location_on_outlined,
                                text: _event.isOnline
                                    ? AppStrings.onlineVenue(_event.venue)
                                    : _event.venue,
                              ),
                              _InfoRow(
                                icon: Icons.groups_outlined,
                                text: AppStrings.organizerRegistered(
                                  _event.organizer,
                                  _event.registeredCount,
                                ),
                              ),
                              if (_event.registrationUrl?.isNotEmpty == true)
                                _InfoRow(
                                  icon: Icons.link_rounded,
                                  text: 'Registration link: ${_event.registrationUrl}',
                                ),
                              if (!_event.isFree) ...[
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.chipTintBg,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusMedium,
                                    ),
                                  ),
                                  child: Text(
                                    AppStrings.paymentDemoNotice,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: context.chipTintFg,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              Text(
                                AppStrings.aboutTitle,
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _event.description,
                                style: textTheme.bodyLarge?.copyWith(
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            GlassCard(
              enableBlur: true,
              borderRadius: BorderRadius.zero,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: SafeArea(
                top: false,
                child: ResponsiveCenter(
                  maxWidth: 720,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Opacity(
                        opacity: (_canWrite || _event.isRegistered)
                            ? 1.0
                            : 0.62,
                        child: GradientButton(
                          label: _event.isRegistered
                              ? AppStrings.registeredButton
                              : AppStrings.registerButton,
                          isLoading: _isMutating && !_event.isRegistered,
                          isCompleted: _event.isRegistered,
                          onPressed: _event.isRegistered
                              ? null
                              : _handleRegister,
                        ),
                      ),
                      if (_event.isRegistered) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 48,
                          child: TextButton(
                            onPressed: _isMutating
                                ? null
                                : _handleCancelRegistration,
                            child: Text(
                              AppStrings.cancelRegistration,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({required this.label, this.textColor, this.backgroundColor});

  final String label;
  final Color? textColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor ?? context.chipTintBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: textColor ?? context.chipTintFg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: context.mutedSurface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          border: Border.all(color: context.borderColor.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: context.accentColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontSize: 14.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
