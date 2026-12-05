import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'search_screen.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/engagement_models.dart';
import '../models/event.dart';
import '../models/mentor_request.dart';
import '../models/mentor_status.dart';
import '../models/plan_type.dart';
import '../models/story.dart';
import '../models/student.dart';
import '../models/today_plan.dart';
import '../models/vibe.dart';
import '../services/block_service.dart';
import '../services/campus_feed_service.dart';
import '../services/engagement_service.dart';
import '../services/event_service.dart';
import '../services/match_service.dart';
import '../services/notification_service.dart';
import '../services/plan_service.dart';
import '../services/profile_service.dart';
import '../services/senior_service.dart';
import '../services/story_service.dart';
import '../services/supabase_config.dart';
import '../services/supabase_error_mapper.dart';
import '../services/verification_service.dart';
import '../services/vibe_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/home/campus_pulse_section.dart';
import '../widgets/home/current_vibe_card.dart';
import '../widgets/home/daily_drop_card.dart';
import '../widgets/home/home_bento_row.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/home_shimmer_skeleton.dart';
import '../widgets/home/open_jams_section.dart';
import '../widgets/home/promo_strip_card.dart';
import '../widgets/home/recently_active_section.dart';
import '../widgets/home/safety_strip_card.dart';
import '../widgets/home/seniors_guidance_banner.dart';
import '../widgets/home/story_row.dart';
import '../widgets/home/today_plan_hero_card.dart';
import '../widgets/home/today_progress_card.dart';
import '../widgets/home/upcoming_events_section.dart';
import '../widgets/home/vibe_match_section.dart';
import '../widgets/notification_panel.dart';
import '../widgets/responsive_center.dart';
import '../widgets/safety_tips_sheet.dart';
import '../widgets/verified_action_guard.dart';
import 'college_details_screen.dart';
import 'create_story_screen.dart';
import 'engagement_hub_screen.dart';
import 'event_detail_screen.dart';
import 'invite_friends_screen.dart';
import 'matches_screen.dart';
import 'mentor_inbox_screen.dart';
import 'safety_hub_screen.dart';
import 'seniors_screen.dart';
import 'story_viewer_screen.dart';
import 'user_profile_screen.dart';
import 'verification_status_screen.dart';
import 'vibe_match_screen.dart';

/// Home screen ("Candy Bento + Glass"): Header, WeekStrip, Today's Vibe Hero,
/// 2-column Bento grid, Progress ring, Pulse, Open jams, Events, Promo, Seniors & Safety.
class TodayPlanScreen extends StatefulWidget {
  const TodayPlanScreen({
    super.key,
    this.user,
    this.userNotifier,
    this.planService,
    this.matchService,
    this.eventService,
    this.blockService,
    this.campusFeedService,
    this.seniorService,
    this.storyService,
    this.vibeService,
    this.onViewAllEvents,
    this.onOpenNotifications,
  }) : assert(user != null || userNotifier != null);

  final AppUser? user;
  final ValueNotifier<AppUser>? userNotifier;
  final PlanService? planService;
  final MatchService? matchService;
  final EventService? eventService;
  final BlockService? blockService;
  final CampusFeedService? campusFeedService;
  final SeniorService? seniorService;
  final StoryService? storyService;
  final VibeService? vibeService;
  final VoidCallback? onViewAllEvents;
  final VoidCallback? onOpenNotifications;

  @override
  State<TodayPlanScreen> createState() => _TodayPlanScreenState();
}

class _TodayPlanScreenState extends State<TodayPlanScreen> {
  late final PlanService _planService;
  late final MatchService _matchService;
  late final EventService _eventService;
  late final BlockService _blockService;
  late final CampusFeedService _campusFeedService;
  late final SeniorService _seniorService;
  late final StoryService _storyService;
  late final VibeService _vibeService;
  final _profileService = const ProfileService();
  final _verificationService = const VerificationService();
  final _engagementService = const EngagementService();
  final _noteController = TextEditingController();

  StreamSubscription<List<MentorRequest>>? _seniorRequestsSub;
  StreamSubscription<AppUser>? _verificationSub;
  final Set<String> _seenSeniorEventKeys = <String>{};
  bool _hasSeededSeniorRequests = false;
  List<String> _mentorAvatars = const [];
  bool _isApprovedMentor = false;
  int _pendingIncomingCount = 0;

  late AppUser _user;
  late DateTime _selectedDate;
  PlanType? _selectedType;
  TodayPlan? _savedPlan;
  List<Student> _matchedStudents = const [];
  Map<PlanType, int> _planCounts = const {};
  List<Event> _upcomingEvents = const [];
  List<StoryAuthorGroup> _storyGroups = const [];
  UserVibe? _activeVibe;
  List<VibeMatchSuggestion> _vibeMatches = const [];
  DailyDropState? _dailyDrop;
  bool _updatingVibe = false;
  DailyQuest _dailyQuest = const DailyQuest(
    id: 'q-1',
    title: 'Say hi to 1 new person',
    subtitle: '+1 day streak',
    emoji: '⚡',
  );
  List<OpenJam> _openJams = const [];
  int _celebrationTick = 0;

  bool _isInitialLoading = true;
  bool _isMutating = false;
  String? _loadError;

  bool get _isFemale => _user.gender?.toLowerCase() == 'female';
  int get _totalStreakDays =>
      _planService.streakDays + _campusFeedService.bonusStreakDays;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool get _isViewingToday => _isSameDay(_selectedDate, DateTime.now());

  List<WeekDayItem> _buildWeekDays() {
    final now = DateTime.now();
    final today = _dateOnly(now);
    final sundayOffset = today.weekday % 7;
    final weekStart = today.subtract(Duration(days: sundayOffset));
    const labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return List.generate(7, (i) {
      final date = weekStart.add(Duration(days: i));
      final hasEvents = _upcomingEvents.any(
        (e) => _isSameDay(e.dateTime, date),
      );
      final isToday = _isSameDay(date, today);
      final hasTodayActivity =
          isToday && (_savedPlan != null || _dailyQuest.isCompleted);
      return WeekDayItem(
        date: date,
        shortLabel: labels[i],
        dayNumber: date.day,
        hasActivity: hasTodayActivity || hasEvents,
      );
    });
  }

  String _formatDateLabel(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = _dateOnly(now);
    _user = widget.userNotifier?.value ?? widget.user!;
    _planService = widget.planService ?? const PlanService();
    _matchService = widget.matchService ?? const MatchService();
    _eventService = widget.eventService ?? const EventService();
    _blockService = widget.blockService ?? const BlockService();
    _campusFeedService = widget.campusFeedService ?? const CampusFeedService();
    _seniorService = widget.seniorService ?? const SeniorService();
    _storyService = widget.storyService ?? const StoryService();
    _vibeService = widget.vibeService ?? const VibeService();
    widget.userNotifier?.addListener(_onUserChanged);
    _blockService.changes.addListener(_onBlockListChanged);
    _eventService.changes.addListener(_onExternalDataChanged);
    _campusFeedService.changes.addListener(_onExternalDataChanged);
    _seniorService.changes.addListener(_loadSeniorBannerData);
    _storyService.changes.addListener(_onSocialFeedChanged);
    _vibeService.changes.addListener(_onSocialFeedChanged);
    _seniorRequestsSub = _seniorService.watchMyRequests().listen(
      _onSeniorRequestsUpdated,
      onError: (_) {},
    );
    if (SupabaseConfig.isEnabled && !_user.isApproved) {
      _verificationSub = _verificationService.watchMyProfile(_user).listen((
        updated,
      ) {
        if (!mounted) return;
        setState(() => _user = updated);
        widget.userNotifier?.value = updated;
        if (updated.isApproved) {
          _verificationSub?.cancel();
          _verificationSub = null;
        }
      }, onError: (_) {});
    }
    _loadInitialData();
  }

  @override
  void dispose() {
    _verificationSub?.cancel();
    _seniorRequestsSub?.cancel();
    widget.userNotifier?.removeListener(_onUserChanged);
    _blockService.changes.removeListener(_onBlockListChanged);
    _eventService.changes.removeListener(_onExternalDataChanged);
    _campusFeedService.changes.removeListener(_onExternalDataChanged);
    _seniorService.changes.removeListener(_loadSeniorBannerData);
    _storyService.changes.removeListener(_onSocialFeedChanged);
    _vibeService.changes.removeListener(_onSocialFeedChanged);
    _noteController.dispose();
    super.dispose();
  }

  void _onSeniorRequestsUpdated(List<MentorRequest> requests) {
    if (!mounted) return;
    final pendingCount = requests
        .where(
          (r) =>
              r.direction == MentorRequestDirection.incoming &&
              r.status == MentorRequestStatus.pending &&
              !_blockService.isBlocked(r.otherUserId),
        )
        .length;

    if (!_hasSeededSeniorRequests) {
      for (final r in requests) {
        _seenSeniorEventKeys.add('${r.id}_${r.status.name}');
      }
      _hasSeededSeniorRequests = true;
    } else {
      for (final r in requests) {
        if (_blockService.isBlocked(r.otherUserId)) continue;
        final key = '${r.id}_${r.status.name}';
        if (!_seenSeniorEventKeys.add(key)) continue;
        if (r.direction == MentorRequestDirection.incoming &&
            r.status == MentorRequestStatus.pending) {
          NotificationService.instance.pushBanner(
            AppNotification(
              id: 'mentor_in_${r.id}',
              title: '${r.senior.name} sent a mentor request',
              body: r.message,
              type: AppNotificationType.buddyRequest,
              createdAt: r.createdAt,
              avatarEmoji: r.senior.emojiAvatar,
            ),
          );
        } else if (r.direction == MentorRequestDirection.outgoing &&
            r.status == MentorRequestStatus.accepted) {
          NotificationService.instance.pushBanner(
            AppNotification(
              id: 'mentor_acc_${r.id}',
              title: '${r.senior.name} accepted your request',
              body: 'Tap to start mentoring chat',
              type: r.conversationId != null
                  ? AppNotificationType.chat
                  : AppNotificationType.buddyAccepted,
              createdAt: r.respondedAt ?? r.createdAt,
              conversationId: r.conversationId,
              avatarEmoji: r.senior.emojiAvatar,
            ),
          );
        }
      }
    }

    setState(() {
      _pendingIncomingCount = pendingCount;
    });
  }

  Future<void> _loadSeniorBannerData() async {
    try {
      final seniors = await _seniorService.getSeniors();
      final mentorStatus = await _seniorService.getMyMentorStatus();
      if (!mounted) return;
      setState(() {
        _mentorAvatars = seniors
            .where((s) => !_blockService.isBlocked(s.id))
            .take(3)
            .map((s) => s.emojiAvatar)
            .toList();
        _isApprovedMentor = mentorStatus.status == MentorStatus.approved;
      });
    } catch (_) {
      // Non-fatal if Ask a Senior schema has not been applied yet.
    }
  }

  void _onExternalDataChanged() {
    if (!mounted) return;
    _loadInitialData(showSkeleton: false);
  }

  Future<void> _onSocialFeedChanged() async {
    if (!mounted) return;
    try {
      final stories = await _storyService
          .getStoryFeed(currentUserId: _user.id)
          .catchError((_) => _storyGroups);
      final vibe = await _vibeService.getMyVibe().catchError((_) => _activeVibe);
      final vibeMatches = await _vibeService.getVibeMatches().catchError(
        (_) => _vibeMatches,
      );
      if (!mounted) return;
      setState(() {
        _storyGroups = stories;
        _activeVibe = vibe;
        _vibeMatches = vibeMatches;
      });
    } catch (_) {
      // Keep cached feed on transient refresh errors.
    }
  }

  void _onUserChanged() {
    final notifier = widget.userNotifier;
    if (notifier == null || !mounted) return;
    setState(() => _user = notifier.value);
    _loadInitialData(showSkeleton: false);
  }

  void _onBlockListChanged() {
    if (!mounted) return;
    _loadInitialData(showSkeleton: false);
  }

  Future<void> _loadInitialData({bool showSkeleton = true}) async {
    if (showSkeleton) {
      setState(() {
        _isInitialLoading = true;
        _loadError = null;
      });
    }

    try {
      final profile = await _profileService.getProfile(_user);
      final existing = await _planService.getTodayPlan();
      final matches = existing != null
          ? await _matchService.getMatches(
              existing.planType,
              currentUserGender: profile.gender,
            )
          : const <Student>[];
      final allEvents = await _eventService.getEvents();
      final visibleEvents = allEvents
          .where((e) => !e.isGirlsOnly || _isFemaleFor(profile))
          .toList();
      final counts = _matchService.getPlanCounts();
      final quest = await _campusFeedService.getTodayQuest();
      final jams = await _campusFeedService.getOpenJams();
      final socialFutures = await Future.wait<dynamic>([
        _storyService
            .getStoryFeed(currentUserId: profile.id)
            .catchError((_) => const <StoryAuthorGroup>[]),
        _vibeService.getMyVibe().catchError((_) => null),
        _vibeService
            .getVibeMatches()
            .catchError((_) => const <VibeMatchSuggestion>[]),
        _engagementService
            .getTodayDailyDrop()
            .then<DailyDropState?>((v) => v, onError: (_) => null),
        _loadSeniorBannerData(),
      ]);
      final stories = socialFutures[0] as List<StoryAuthorGroup>;
      final vibe = socialFutures[1] as UserVibe?;
      final vibeMatches = socialFutures[2] as List<VibeMatchSuggestion>;
      final dailyDrop = socialFutures[3] as DailyDropState?;

      if (!mounted) return;
      setState(() {
        _user = profile;
        _savedPlan = existing;
        _matchedStudents = matches;
        _upcomingEvents = visibleEvents;
        _planCounts = counts;
        _dailyQuest = quest;
        _openJams = jams;
        _storyGroups = stories;
        _activeVibe = vibe;
        _vibeMatches = vibeMatches;
        _dailyDrop = dailyDrop;
        _isInitialLoading = false;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _loadError = AppStrings.homeLoadError;
      });
    }
  }

  bool _isFemaleFor(AppUser user) => user.gender?.toLowerCase() == 'female';

  Future<void> _handleSavePlan() async {
    if (!ensureVerifiedAction(context, _user)) return;
    final selected = _selectedType;
    if (selected == null) return;

    setState(() => _isMutating = true);
    try {
      await _planService.savePlan(selected, note: _noteController.text);
      final saved = await _planService.getTodayPlan();
      final matches = saved != null
          ? await _matchService.getMatches(
              saved.planType,
              currentUserGender: _user.gender,
            )
          : const <Student>[];
      if (!mounted) return;
      setState(() {
        _savedPlan = saved;
        _matchedStudents = matches;
        _celebrationTick++;
        _isMutating = false;
      });
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.planSaveError,
        ),
        isError: true,
        onRetry: _handleSavePlan,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _handleChangePlan() async {
    setState(() => _isMutating = true);
    try {
      await _planService.clearPlan();
      if (!mounted) return;
      _noteController.clear();
      setState(() {
        _savedPlan = null;
        _selectedType = null;
        _matchedStudents = const [];
      });
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.planClearError,
        isError: true,
        onRetry: _handleChangePlan,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _handleFreeHour() async {
    final current = _savedPlan;
    if (current == null) {
      showAppSnackBar(context, AppStrings.setPlanFirstHint);
      return;
    }
    await _openMatches(current.planType);
  }

  Future<void> _handleQuestComplete() async {
    if (!ensureVerifiedAction(context, _user)) return;
    try {
      final completed = await _campusFeedService.completeTodayQuest();
      if (!mounted) return;
      setState(() => _dailyQuest = completed);
      showAppSnackBar(
        context,
        AppStrings.questCompletedToast(_totalStreakDays),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.homeLoadError,
        ),
        isError: true,
        onRetry: _handleQuestComplete,
      );
    }
  }

  Future<void> _handleToggleJam(OpenJam jam) async {
    if (!ensureVerifiedAction(context, _user)) return;
    try {
      final updated = await _campusFeedService.toggleJoinJam(jam.id);
      if (!mounted) return;
      setState(() {
        _openJams = [
          for (final item in _openJams)
            if (item.id == updated.id) updated else item,
        ];
      });
      showAppSnackBar(
        context,
        updated.isJoined
            ? AppStrings.jamJoinedToast(updated.title)
            : AppStrings.jamLeftToast(updated.title),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.homeLoadError,
        ),
        isError: true,
        onRetry: () => _handleToggleJam(jam),
      );
    }
  }

  Future<void> _handleCreateJam() async {
    if (!ensureVerifiedAction(context, _user)) return;
    final created = await showModalBottomSheet<OpenJam>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateJamSheet(
        campusFeedService: _campusFeedService,
        creatorAvatar: _user.emojiAvatar,
      ),
    );
    if (!mounted || created == null) return;
    setState(() {
      _openJams = [
        created,
        for (final item in _openJams)
          if (item.id != created.id) item,
      ];
    });
    showAppSnackBar(context, AppStrings.jamCreatedToast(created.title));
  }

  void _openVerificationFlow() {
    final target = _user.isPendingReview
        ? VerificationStatusScreen(user: _user)
        : CollegeDetailsScreen(user: _user);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => target));
  }

  Future<void> _openMatches(PlanType planType) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchesScreen(
          planType: planType,
          currentUser: _user,
          matchService: _matchService,
          blockService: _blockService,
        ),
      ),
    );
    if (mounted) {
      _loadInitialData(showSkeleton: false);
    }
  }

  Future<void> _openEventDetail(Event event) async {
    await Navigator.of(context).push<Event>(
      MaterialPageRoute<Event>(
        builder: (_) =>
            EventDetailScreen(event: event, eventService: _eventService),
      ),
    );
    if (mounted) {
      _loadInitialData(showSkeleton: false);
    }
  }

  void _openSeniorsScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SeniorsScreen(
          currentUser: _user,
          seniorService: _seniorService,
          blockService: _blockService,
        ),
      ),
    );
  }

  void _openQuickSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SearchScreen(currentUser: _user, blockService: _blockService),
      ),
    );
  }

  Future<void> _openAddStory() async {
    if (!ensureVerifiedAction(context, _user)) return;
    await Navigator.of(context).push<CampusStory>(
      MaterialPageRoute<CampusStory>(
        builder: (_) =>
            CreateStoryScreen(currentUser: _user, storyService: _storyService),
      ),
    );
    if (mounted) _onSocialFeedChanged();
  }

  Future<void> _openStoryGroup(int index) async {
    if (_storyGroups.isEmpty) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StoryViewerScreen(
          groups: _storyGroups,
          initialGroupIndex: index,
          currentUser: _user,
          storyService: _storyService,
          blockService: _blockService,
        ),
      ),
    );
    if (mounted) _onSocialFeedChanged();
  }

  Future<void> _selectCurrentVibe(StudentVibeType vibe) async {
    if (!ensureVerifiedAction(context, _user)) return;
    setState(() => _updatingVibe = true);
    try {
      final saved = await _vibeService.setMyVibe(vibe);
      final refreshedMatches = await _vibeService.getVibeMatches().catchError(
        (_) => _vibeMatches,
      );
      if (!mounted) return;
      setState(() {
        _activeVibe = saved;
        _vibeMatches = refreshedMatches;
        _updatingVibe = false;
      });
      showAppSnackBar(context, 'Vibe set to ${vibe.emoji} ${vibe.label}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _updatingVibe = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    }
  }

  Future<void> _clearCurrentVibe() async {
    setState(() => _updatingVibe = true);
    try {
      await _vibeService.clearMyVibe();
      final refreshedMatches = await _vibeService.getVibeMatches().catchError(
        (_) => _vibeMatches,
      );
      if (!mounted) return;
      setState(() {
        _activeVibe = null;
        _vibeMatches = refreshedMatches;
        _updatingVibe = false;
      });
      showAppSnackBar(context, 'Current vibe cleared');
    } catch (error) {
      if (!mounted) return;
      setState(() => _updatingVibe = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    }
  }

  Future<void> _openDailyDropSheet() async {
    final state = _dailyDrop;
    if (state == null) return;
    final ctrl = TextEditingController();
    var isAnonymous = true;
    var submitting = false;
    String? inlineError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '☀️ Today’s Daily Drop',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  state.promptText,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (!state.hasResponded) ...[
                  TextField(
                    controller: ctrl,
                    maxLength: 200,
                    maxLines: 3,
                    onChanged: (_) {
                      if (inlineError != null) {
                        setSheetState(() => inlineError = null);
                      }
                    },
                    decoration: const InputDecoration(
                      hintText: 'Your optional reply for today...',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Post anonymously'),
                    subtitle: const Text('Hide your name from the campus feed'),
                    value: isAnonymous,
                    onChanged: submitting
                        ? null
                        : (v) => setSheetState(() => isAnonymous = v),
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      inlineError!,
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  InkButton(
                    label: 'Post Daily Drop reply',
                    isLoading: submitting,
                    onPressed: submitting
                        ? null
                        : () async {
                            if (!ensureVerifiedAction(context, _user)) return;
                            final text = ctrl.text.trim();
                            if (text.length < 2) {
                              setSheetState(
                                () => inlineError =
                                    'Please write at least 2 characters.',
                              );
                              return;
                            }
                            setSheetState(() {
                              submitting = true;
                              inlineError = null;
                            });
                            try {
                              final updated = await _engagementService
                                  .submitDailyDropResponse(
                                    text,
                                    isAnonymous: isAnonymous,
                                  );
                              if (!mounted) return;
                              setState(() => _dailyDrop = updated);
                              if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                              showAppSnackBar(
                                context,
                                'Daily Drop reply shared!',
                              );
                            } catch (e) {
                              if (sheetCtx.mounted) {
                                setSheetState(() {
                                  submitting = false;
                                  inlineError =
                                      SupabaseErrorMapper.friendlyMessage(e);
                                });
                              }
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  'Campus Replies (${state.responseCount})',
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                if (state.recentResponses.isEmpty)
                  Text(
                    'No replies yet today.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  )
                else
                  ...state.recentResponses.take(6).map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${r.displayEmoji} ${r.displayName}',
                              style: Theme.of(ctx).textTheme.labelMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(r.text, style: Theme.of(ctx).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  void _openVibeMatchScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VibeMatchScreen(
          currentUser: _user,
          vibeService: _vibeService,
          blockService: _blockService,
        ),
      ),
    );
  }

  void _openUserProfileFromVibe(VibeMatchSuggestion suggestion) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UserProfileScreen(
          userId: suggestion.id,
          currentUser: _user,
          blockService: _blockService,
        ),
      ),
    );
  }

  Widget _maybeEntrance(Widget child, {int delayMs = 0}) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return child
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 280.ms)
        .slideY(begin: 0.04, end: 0, duration: 280.ms);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visibleEvents = _upcomingEvents
        .where((e) => !e.isGirlsOnly || _isFemale)
        .toList();
    final eventsOnSelectedDate = visibleEvents
        .where((e) => _isSameDay(e.dateTime, _selectedDate))
        .length;
    final showSeniorPromo = _dailyQuest.isCompleted;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: _isInitialLoading
            ? const HomeShimmerSkeleton()
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Mascot(mood: MascotMood.sleepy, size: 72),
                      const SizedBox(height: 16),
                      Text(
                        _loadError!,
                        style: textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      InkButton(
                        label: AppStrings.retry,
                        expand: false,
                        onPressed: _loadInitialData,
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                color: context.accentColor,
                backgroundColor: context.surfaceColor,
                onRefresh: () => _loadInitialData(showSkeleton: false),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    16,
                    20,
                    AppTheme.bottomNavClearance,
                  ),
                  child: ResponsiveCenter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _maybeEntrance(
                          HomeHeader(
                            user: _user,
                            streakDays: _totalStreakDays,
                            onSearchTap: _openQuickSearch,
                            onNotificationsTap:
                                widget.onOpenNotifications ??
                                () => showNotificationPanel(
                                  context,
                                  currentUser: _user,
                                ),
                          ),
                        ),
                        if (!_user.isApproved) ...[
                          const SizedBox(height: 12),
                          _VerificationReviewBanner(
                            user: _user,
                            onTap: _openVerificationFlow,
                          ),
                        ],
                        const SizedBox(height: 16),

                        _maybeEntrance(
                          WeekStrip(
                            days: _buildWeekDays(),
                            selectedDate: _selectedDate,
                            onSelectDate: (date) {
                              setState(() => _selectedDate = _dateOnly(date));
                            },
                          ),
                          delayMs: 30,
                        ),
                        const SizedBox(height: 16),

                        _maybeEntrance(
                          CampusStoryRow(
                            currentUser: _user,
                            groups: _storyGroups,
                            onAddStory: _openAddStory,
                            onOpenGroup: _openStoryGroup,
                          ),
                          delayMs: 45,
                        ),
                        const SizedBox(height: 18),

                        _maybeEntrance(
                          TodayPlanHeroCard(
                            savedPlan: _savedPlan,
                            selectedType: _selectedType,
                            noteController: _noteController,
                            matchedStudents: _matchedStudents,
                            isMutating: _isMutating,
                            celebrationTick: _celebrationTick,
                            isViewingToday: _isViewingToday,
                            selectedDateLabel: _formatDateLabel(_selectedDate),
                            eventsOnSelectedDate: eventsOnSelectedDate,
                            onBackToToday: () {
                              setState(
                                () => _selectedDate = _dateOnly(DateTime.now()),
                              );
                            },
                            onSelectPlan: (type) {
                              setState(() => _selectedType = type);
                            },
                            onSavePlan: _handleSavePlan,
                            onViewMatches: () {
                              if (_savedPlan != null) {
                                _openMatches(_savedPlan!.planType);
                              }
                            },
                            onChangePlan: _handleChangePlan,
                          ),
                          delayMs: 60,
                        ),
                        const SizedBox(height: 16),

                        _maybeEntrance(
                          CurrentVibeCard(
                            activeVibe: _activeVibe,
                            isUpdating: _updatingVibe,
                            onSelectVibe: _selectCurrentVibe,
                            onClearVibe: _clearCurrentVibe,
                          ),
                          delayMs: 85,
                        ),
                        const SizedBox(height: 16),

                        _maybeEntrance(
                          HomeBentoRow(
                            hasSavedPlan: _savedPlan != null,
                            dailyQuest: _dailyQuest,
                            streakDays: _totalStreakDays,
                            onFreeHourTap: _handleFreeHour,
                            onQuestComplete: _handleQuestComplete,
                          ),
                          delayMs: 100,
                        ),
                        const SizedBox(height: 16),

                        _maybeEntrance(
                          TodayProgressCard(
                            hasVibeToday: _savedPlan != null,
                            questDone: _dailyQuest.isCompleted,
                            eventsCount: visibleEvents.length,
                          ),
                          delayMs: 130,
                        ),
                        const SizedBox(height: 24),

                        _maybeEntrance(
                          CampusPulseSection(
                            planCounts: _planCounts,
                            onPlanTap: _openMatches,
                          ),
                          delayMs: 160,
                        ),
                        const SizedBox(height: 24),

                        _maybeEntrance(
                          VibeMatchSection(
                            suggestions: _vibeMatches,
                            onSeeAllTap: _openVibeMatchScreen,
                            onSuggestionTap: _openUserProfileFromVibe,
                            onInviteTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => InviteFriendsScreen(
                                    currentUser: _user,
                                  ),
                                ),
                              );
                            },
                          ),
                          delayMs: 175,
                        ),
                        if (_dailyDrop != null) ...[
                          const SizedBox(height: 16),
                          _maybeEntrance(
                            DailyDropCard(
                              dailyDrop: _dailyDrop!,
                              onAnswer: _openDailyDropSheet,
                              onOpenAuraHub: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => EngagementHubScreen(
                                      currentUser: _user,
                                      engagementService: _engagementService,
                                    ),
                                  ),
                                );
                              },
                              onOpenSafetyHub: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => SafetyHubScreen(currentUser: _user),
                                  ),
                                );
                              },
                            ),
                            delayMs: 182,
                          ),
                        ],
                        const SizedBox(height: 24),

                        _maybeEntrance(
                          OpenJamsSection(
                            jams: _openJams,
                            isLockedByVerification: !_user.isApproved,
                            onToggleJoin: _handleToggleJam,
                            onCreateJam: _handleCreateJam,
                          ),
                          delayMs: 190,
                        ),
                        const SizedBox(height: 24),

                        _maybeEntrance(
                          UpcomingEventsSection(
                            events: visibleEvents,
                            onViewAllTap: widget.onViewAllEvents ?? () {},
                            onEventTap: _openEventDetail,
                          ),
                          delayMs: 220,
                        ),
                        const SizedBox(height: 20),

                        _maybeEntrance(
                          PromoStripCard(
                            showSeniorPromo: showSeniorPromo,
                            onTap: showSeniorPromo
                                ? _openSeniorsScreen
                                : _handleQuestComplete,
                          ),
                          delayMs: 250,
                        ),
                        const SizedBox(height: 20),

                        if (_matchedStudents.isNotEmpty) ...[
                          _maybeEntrance(
                            RecentlyActiveSection(
                              students: _matchedStudents,
                              onSeeAllTap: () {
                                if (_savedPlan != null) {
                                  _openMatches(_savedPlan!.planType);
                                }
                              },
                              onStudentTap: (_) {
                                if (_savedPlan != null) {
                                  _openMatches(_savedPlan!.planType);
                                }
                              },
                            ),
                            delayMs: 270,
                          ),
                          const SizedBox(height: 20),
                        ],

                        _maybeEntrance(
                          SeniorsGuidanceBanner(
                            mentorAvatars: _mentorAvatars,
                            isApprovedMentor: _isApprovedMentor,
                            pendingIncomingCount: _pendingIncomingCount,
                            onExploreTap: _openSeniorsScreen,
                            onInboxTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => MentorInboxScreen(
                                    seniorService: _seniorService,
                                    blockService: _blockService,
                                  ),
                                ),
                              );
                            },
                          ),
                          delayMs: 300,
                        ),
                        const SizedBox(height: 16),

                        _maybeEntrance(
                          SafetyStripCard(
                            onSafetyTipsTap: () {
                              showSafetyTipsSheet(
                                context,
                                _blockService.safetyTips,
                              );
                            },
                          ),
                          delayMs: 330,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _VerificationReviewBanner extends StatelessWidget {
  const _VerificationReviewBanner({required this.user, required this.onTap});

  final AppUser user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: AppStrings.homePendingReviewBanner,
      child: BentoTile(
        tone: CandyTone.peach,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_top_rounded,
              color: AppColors.accentPeach,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppStrings.homePendingReviewBanner,
                style: textTheme.bodySmall?.copyWith(
                  color: context.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              color: context.secondaryText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateJamSheet extends StatefulWidget {
  const _CreateJamSheet({
    required this.campusFeedService,
    required this.creatorAvatar,
  });

  final CampusFeedService campusFeedService;
  final String creatorAvatar;

  @override
  State<_CreateJamSheet> createState() => _CreateJamSheetState();
}

class _CreateJamSheetState extends State<_CreateJamSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _timeController = TextEditingController(text: 'Now • Main Canteen');

  int _spots = 4;
  bool _submitting = false;
  String? _errorText;

  static const _titlePresets = [
    '🧋 Canteen chai & catchup',
    '🎧 Library Lo-Fi study',
    '👾 DSA & coffee grind',
    '🛹 Sunset quad hangout',
  ];

  static const _timePresets = [
    'Now • Main Canteen',
    '5:00 PM • Central Lawn',
    '6:30 PM • Library 2F',
  ];

  static const _spotOptions = [2, 3, 4, 6, 8];

  @override
  void dispose() {
    _titleController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final created = await widget.campusFeedService.createOpenJam(
        title: _titleController.text.trim(),
        timeLabel: _timeController.text.trim(),
        spotsLeft: _spots,
        creatorAvatar: widget.creatorAvatar,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.homeLoadError,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.86;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: GlassCard(
          enableBlur: true,
          blurSigma: 24,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.borderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('🪩', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.createJamTitle,
                          style: textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.createJamSubtitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: context.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.jamTitleLabel,
                            style: textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final preset in _titlePresets)
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(preset),
                                  onPressed: _submitting
                                      ? null
                                      : () => _titleController.text = preset,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _titleController,
                            maxLength: 80,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: AppStrings.jamTitleHint,
                              counterText: '',
                            ),
                            validator: (value) {
                              final trimmed = (value ?? '').trim();
                              if (trimmed.length < 3) {
                                return 'Enter at least 3 characters.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.jamTimeLabel,
                            style: textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final preset in _timePresets)
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(preset),
                                  onPressed: _submitting
                                      ? null
                                      : () => _timeController.text = preset,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _timeController,
                            maxLength: 60,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              hintText: AppStrings.jamTimeHint,
                              counterText: '',
                            ),
                            validator: (value) {
                              final trimmed = (value ?? '').trim();
                              if (trimmed.length < 3) {
                                return 'Add time & spot (at least 3 characters).';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.jamSpotsLabel,
                            style: textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final count in _spotOptions)
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text('$count spots'),
                                  selected: _spots == count,
                                  onSelected: _submitting
                                      ? null
                                      : (_) => setState(() => _spots = count),
                                ),
                            ],
                          ),
                          if (_errorText != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _errorText!,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(AppStrings.createJamSubmit),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
