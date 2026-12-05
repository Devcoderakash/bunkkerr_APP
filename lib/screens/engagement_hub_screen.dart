import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/engagement_models.dart';
import '../services/engagement_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import 'weekly_recap_screen.dart';

/// Aura ledger, Campus Title, Streaks (+ monthly recovery), Kudos & Friends/Crews Leaderboards.
class EngagementHubScreen extends StatefulWidget {
  const EngagementHubScreen({
    super.key,
    required this.currentUser,
    this.engagementService = const EngagementService(),
  });

  final AppUser currentUser;
  final EngagementService engagementService;

  @override
  State<EngagementHubScreen> createState() => _EngagementHubScreenState();
}

class _EngagementHubScreenState extends State<EngagementHubScreen> {
  bool _loading = true;
  String? _error;
  AuraSummary? _aura;
  StreakSummary? _streaks;
  LeaderboardsData _leaderboards = const LeaderboardsData();
  bool _showCrewsBoard = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.engagementService.getMyAuraSummary(),
        widget.engagementService.getMyStreaks(),
        widget.engagementService.getWeeklyLeaderboards(),
      ]);
      if (!mounted) return;
      setState(() {
        _aura = results[0] as AuraSummary;
        _streaks = results[1] as StreakSummary;
        _leaderboards = results[2] as LeaderboardsData;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(e);
      });
    }
  }

  Future<void> _toggleAuraNumber(bool value) async {
    setState(() => _busy = true);
    try {
      await widget.engagementService.setAuraVisibility(value);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      showAppSnackBar(
        context,
        value ? 'Aura score visible on your profile' : 'Aura score hidden (title shown)',
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recoverStreak() async {
    setState(() => _busy = true);
    try {
      final updated = await widget.engagementService.recoverVibeStreak();
      if (!mounted) return;
      setState(() => _streaks = updated);
      showAppSnackBar(context, 'Vibe streak restored with your monthly pass!');
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Campus Aura & Streaks'),
        actions: [
          IconButton(
            tooltip: 'Weekly Recap',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => WeeklyRecapScreen(
                    currentUser: widget.currentUser,
                    engagementService: widget.engagementService,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.auto_graph_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? SingleChildScrollView(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: _load, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    children: [
                      if (_aura != null) _buildTitleHero(context, textTheme, _aura!),
                      const SizedBox(height: 14),
                      if (_streaks != null) _buildStreaksCard(context, textTheme, _streaks!),
                      const SizedBox(height: 14),
                      _buildLeaderboardCard(context, textTheme),
                      const SizedBox(height: 14),
                      if (_aura != null) _buildKudosCard(context, textTheme, _aura!),
                      const SizedBox(height: 14),
                      if (_aura != null && _aura!.recentEntries.isNotEmpty)
                        _buildAuraLedgerCard(context, textTheme, _aura!),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildTitleHero(BuildContext context, TextTheme textTheme, AuraSummary aura) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.chipTintBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(aura.titleEmoji, style: const TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR CAMPUS TITLE', style: textTheme.labelSmall),
                    Text(
                      aura.campusTitle,
                      style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (aura.titleSubtitle.isNotEmpty)
                      Text(aura.titleSubtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: context.mutedSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  aura.showAuraNumber
                      ? '✨ ${aura.totalAura} Aura • +${aura.weeklyAura} this week'
                      : '✨ Aura number hidden (+${aura.weeklyAura} this week)',
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _toggleAuraNumber(!aura.showAuraNumber),
                icon: Icon(
                  aura.showAuraNumber ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 16,
                ),
                label: Text(aura.showAuraNumber ? 'Hide number' : 'Show number'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreaksCard(BuildContext context, TextTheme textTheme, StreakSummary streaks) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity Streaks', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            'Calculated server-side from your real vibes, meetups & crew check-ins.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _StreakPill(emoji: '🔥', label: 'Vibe streak', days: streaks.vibeStreak)),
              const SizedBox(width: 8),
              Expanded(child: _StreakPill(emoji: '🤝', label: 'Buddy', days: streaks.buddyStreak)),
              const SizedBox(width: 8),
              Expanded(child: _StreakPill(emoji: '🪩', label: 'Crew', days: streaks.crewStreak)),
            ],
          ),
          if (streaks.canRecoverVibeStreak) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Missed yesterday? Use your free monthly streak pass.',
                    style: textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: 8),
                InkButton(
                  label: 'Recover',
                  expand: false,
                  height: 42,
                  onPressed: _busy ? null : _recoverStreak,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLeaderboardCard(BuildContext context, TextTheme textTheme) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Circle Standings',
                      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Friends & Crews only — resets weekly, real activity only.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(value: false, label: Text('Friends')),
              ButtonSegment<bool>(value: true, label: Text('Crews')),
            ],
            selected: {_showCrewsBoard},
            onSelectionChanged: (s) => setState(() => _showCrewsBoard = s.first),
          ),
          const SizedBox(height: 12),
          if (!_showCrewsBoard) ...[
            if (_leaderboards.friends.isEmpty)
              Text('Connect with buddies or followers to see your weekly circle standing.', style: textTheme.bodySmall)
            else
              ...List.generate(_leaderboards.friends.length, (i) {
                final entry = _leaderboards.friends[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text('#${i + 1}', style: textTheme.labelMedium),
                      ),
                      Text(entry.emojiAvatar, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          entry.isSelf ? '${entry.name} (You)' : entry.name,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: entry.isSelf ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ),
                      Text('${entry.weeklyScore} pts', style: textTheme.labelLarge),
                    ],
                  ),
                );
              }),
          ] else ...[
            if (_leaderboards.crews.isEmpty)
              Text('Join or create a Crew to see weekly Crew standings.', style: textTheme.bodySmall)
            else
              ...List.generate(_leaderboards.crews.length, (i) {
                final entry = _leaderboards.crews[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text('#${i + 1}', style: textTheme.labelMedium),
                      ),
                      Text(entry.avatarEmoji, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${entry.name} • ${entry.memberCount} members',
                          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text('${entry.weeklyScore} pts', style: textTheme.labelLarge),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Widget _buildKudosCard(BuildContext context, TextTheme textTheme, AuraSummary aura) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Campus Kudos (${aura.totalKudos})',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (aura.totalKudos == 0)
            Text(
              'No kudos received yet — help a peer out or show up to meetups!',
              style: textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: KudosType.values.map((t) {
                final count = aura.kudosCounts[t] ?? 0;
                return Chip(
                  label: Text('${t.emoji} ${t.label} ($count)'),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildAuraLedgerCard(BuildContext context, TextTheme textTheme, AuraSummary aura) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent Aura Log', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...aura.recentEntries.take(8).map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(child: Text(e.actionLabel, style: textTheme.bodySmall)),
                  Text(
                    '+${e.points}',
                    style: textTheme.labelLarge?.copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({
    required this.emoji,
    required this.label,
    required this.days,
  });

  final String emoji;
  final String label;
  final int days;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 2),
          Text('$days d', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text(label, style: textTheme.labelSmall, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
