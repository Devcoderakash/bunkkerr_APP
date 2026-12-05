import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/meetup_plan.dart';
import '../services/block_service.dart';
import '../services/meetup_plan_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';
import 'circle_checkin_screen.dart';
import 'connections_screen.dart';
import 'create_plan_screen.dart';
import 'crews_screen.dart';
import 'hackathon_teams_screen.dart';
import 'plan_detail_screen.dart';

/// Dedicated Plans discovery tab ("Find people. Make plans. Experience college life.")
/// plus quick community hubs: Hackathon Teams, Crews, Buddies & Circle Check-in.
class PlansScreen extends StatefulWidget {
  const PlansScreen({
    super.key,
    required this.userListenable,
    this.planService,
    this.blockService,
  });

  final ValueListenable<AppUser> userListenable;
  final MeetupPlanService? planService;
  final BlockService? blockService;

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  late final MeetupPlanService _planService;
  late final BlockService _blockService;
  final _searchController = TextEditingController();
  final _areaController = TextEditingController();
  Timer? _debounce;

  List<MeetupPlan> _plans = const [];
  MeetupCategory? _category;
  PlanWhenFilter _when = PlanWhenFilter.all;
  DateTime? _specificDate;
  bool? _freeOnly;
  bool _collegeOnly = false;
  bool _girlsOnly = false;
  bool _loading = true;
  String? _error;

  AppUser get _user => widget.userListenable.value;
  bool get _canShowGirlsOnly =>
      _user.isApproved && _user.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _planService = widget.planService ?? const MeetupPlanService();
    _blockService = widget.blockService ?? const BlockService();
    widget.userListenable.addListener(_onChanged);
    _planService.changes.addListener(_onChanged);
    _blockService.changes.addListener(_onChanged);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.userListenable.removeListener(_onChanged);
    _planService.changes.removeListener(_onChanged);
    _blockService.changes.removeListener(_onChanged);
    _searchController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    _load(showSpinner: false);
  }

  void _onFilterTyping() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _load(showSpinner: false);
    });
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rows = await _planService.getPlans(
        category: _category,
        when: _when,
        specificDate: _specificDate,
        area: _areaController.text,
        freeOnly: _freeOnly,
        collegeOnly: _collegeOnly,
        girlsOnly: _girlsOnly && _canShowGirlsOnly,
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _plans = rows;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(
          e,
          fallback: 'Could not load campus plans right now.',
        );
      });
    }
  }

  Future<void> _pickSpecificDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _specificDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _when = PlanWhenFilter.date;
      _specificDate = picked;
    });
    _load();
  }

  Future<void> _openCreatePlan() async {
    if (!ensureVerifiedAction(context, _user)) return;
    final createdId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) =>
            CreatePlanScreen(currentUser: _user, planService: _planService),
      ),
    );
    if (createdId != null && mounted) {
      _load(showSpinner: false);
    }
  }

  String _formatDateLabel(MeetupPlan p) {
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
    return '${p.planDate.day} ${months[p.planDate.month - 1]} • ${p.planTime}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: 920,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Plans', style: textTheme.headlineMedium),
                        Text(
                          'Find people. Make plans. Experience college life.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _openCreatePlan,
                    style: FilledButton.styleFrom(
                      backgroundColor: context.accentColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Create plan'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Community Hub shortcuts (Hackathon Teams, Crews, Buddies, Circle Check-in)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _HubPill(
                      emoji: '👾',
                      label: 'Hackathon Teams',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              HackathonTeamsScreen(currentUser: _user),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HubPill(
                      emoji: '🪩',
                      label: 'Crews (3–6)',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CrewsScreen(currentUser: _user),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HubPill(
                      emoji: '🤝',
                      label: 'Buddies',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ConnectionsScreen(
                            currentUser: _user,
                            blockService: _blockService,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HubPill(
                      emoji: '📍',
                      label: 'Circle Check-in',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              CircleCheckinScreen(currentUser: _user),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Search & Area filter row
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => _onFilterTyping(),
                      decoration: InputDecoration(
                        hintText: 'Search plans, cafes, movies...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                        filled: true,
                        fillColor: context.surfaceColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _areaController,
                      onChanged: (_) => _onFilterTyping(),
                      decoration: InputDecoration(
                        hintText: 'Area',
                        prefixIcon: const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: context.surfaceColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Categories filter strip
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    PillChip(
                      label: 'All',
                      isSelected: _category == null,
                      onTap: () {
                        setState(() => _category = null);
                        _load();
                      },
                    ),
                    const SizedBox(width: 8),
                    for (final c in MeetupCategory.values) ...[
                      PillChip(
                        label: c.label,
                        emoji: c.emoji,
                        tone: c.tone,
                        isSelected: _category == c,
                        onTap: () {
                          setState(() => _category = _category == c ? null : c);
                          _load();
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // When + Free/Paid + College + Girls Only filters
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipBtn(
                      label: 'Any day',
                      selected: _when == PlanWhenFilter.all,
                      onTap: () {
                        setState(() {
                          _when = PlanWhenFilter.all;
                          _specificDate = null;
                        });
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: 'Today',
                      selected: _when == PlanWhenFilter.today,
                      onTap: () {
                        setState(() {
                          _when = PlanWhenFilter.today;
                          _specificDate = null;
                        });
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: 'Tomorrow',
                      selected: _when == PlanWhenFilter.tomorrow,
                      onTap: () {
                        setState(() {
                          _when = PlanWhenFilter.tomorrow;
                          _specificDate = null;
                        });
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: 'Weekend',
                      selected: _when == PlanWhenFilter.weekend,
                      onTap: () {
                        setState(() {
                          _when = PlanWhenFilter.weekend;
                          _specificDate = null;
                        });
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: _specificDate == null
                          ? 'Pick Date'
                          : '${_specificDate!.day}/${_specificDate!.month}',
                      selected: _when == PlanWhenFilter.date,
                      onTap: _pickSpecificDate,
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: 'Free',
                      selected: _freeOnly == true,
                      onTap: () {
                        setState(
                          () => _freeOnly = _freeOnly == true ? null : true,
                        );
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: 'Paid',
                      selected: _freeOnly == false,
                      onTap: () {
                        setState(
                          () => _freeOnly = _freeOnly == false ? null : false,
                        );
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: 'My College',
                      selected: _collegeOnly,
                      onTap: () {
                        setState(() => _collegeOnly = !_collegeOnly);
                        _load();
                      },
                    ),
                    if (_canShowGirlsOnly) ...[
                      const SizedBox(width: 6),
                      _FilterChipBtn(
                        label: 'Girls Only',
                        selected: _girlsOnly,
                        onTap: () {
                          setState(() => _girlsOnly = !_girlsOnly);
                          _load();
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.only(
                          bottom: AppTheme.bottomNavClearance,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _load,
                                child: const Text(AppStrings.retry),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _plans.isEmpty
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.only(
                          bottom: AppTheme.bottomNavClearance,
                        ),
                        child: Center(
                          child: GlassCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Mascot(mood: MascotMood.happy, size: 56),
                                const SizedBox(height: 10),
                                Text(
                                  'No real plans match these filters yet',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Host the first verified meetup — cafes, movies, study sprints, or campus hangouts.',
                                  style: textTheme.bodySmall,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 14),
                                InkButton(
                                  label: 'Create a plan',
                                  expand: false,
                                  onPressed: _openCreatePlan,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _load(showSpinner: false),
                        child: ListView.separated(
                          padding: const EdgeInsets.only(
                            bottom: AppTheme.bottomNavClearance,
                          ),
                          itemCount: _plans.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final plan = _plans[index];
                            return GlassCard(
                              padding: const EdgeInsets.all(16),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PlanDetailScreen(
                                      plan: plan,
                                      currentUser: _user,
                                      planService: _planService,
                                      blockService: _blockService,
                                    ),
                                  ),
                                );
                                if (mounted) _load(showSpinner: false);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Blob3D(
                                        emoji: plan.category.emoji,
                                        tone: plan.category.tone,
                                        size: 42,
                                        borderRadius: 14,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              plan.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            Text(
                                              '${plan.venueName} • ${plan.area}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: plan.status == PlanStatus.open
                                              ? context.successTintBg
                                              : context.chipTintBg,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          plan.status == PlanStatus.open
                                              ? '${plan.acceptedCount}/${plan.maxParticipants} spots'
                                              : plan.status.label,
                                          style: textTheme.labelSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: plan.status == PlanStatus.open
                                                ? AppColors.success
                                                : context.chipTintFg,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    plan.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _MetaPill(
                                        icon: Icons.schedule_rounded,
                                        label: _formatDateLabel(plan),
                                      ),
                                      _MetaPill(
                                        icon: plan.audience.icon,
                                        label: plan.audience.label,
                                      ),
                                      _MetaPill(
                                        icon: Icons.payments_outlined,
                                        label: plan.isFree
                                            ? 'Free'
                                            : plan.costEstimate,
                                      ),
                                      if (plan.myJoinStatus !=
                                          PlanJoinStatus.none)
                                        _MetaPill(
                                          icon: Icons.check_circle_outline,
                                          label: plan.isHost(_user.id)
                                              ? 'Hosting (${plan.pendingCount} pending)'
                                              : 'Status: ${plan.myJoinStatus.name}',
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      AvatarBadge(
                                        emoji: plan.hostEmoji,
                                        avatarUrl: plan.hostAvatarUrl,
                                        size: 26,
                                        emojiSize: 13,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Hosted by ${plan.hostName}${plan.hostHandle != null ? ' (@${plan.hostHandle})' : ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.bodySmall,
                                        ),
                                      ),
                                      Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 14,
                                        color: context.secondaryText,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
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

class _HubPill extends StatelessWidget {
  const _HubPill({
    required this.emoji,
    required this.label,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Text(emoji, style: const TextStyle(fontSize: 14)),
      label: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      backgroundColor: context.surfaceColor,
      side: BorderSide(color: context.borderColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      onPressed: onTap,
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  const _FilterChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: context.accentColor.withValues(alpha: 0.2),
      backgroundColor: context.surfaceColor,
      side: BorderSide(
        color: selected ? context.accentColor : context.borderColor,
      ),
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: selected ? context.accentColor : context.primaryText,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: context.secondaryText),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
