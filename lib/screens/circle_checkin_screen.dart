import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/community_models.dart';
import '../services/community_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Privacy-first Manual Circle Check-in screen (no live GPS, default nobody, ghost mode).
class CircleCheckinScreen extends StatefulWidget {
  const CircleCheckinScreen({
    super.key,
    required this.currentUser,
    this.communityService,
  });

  final AppUser currentUser;
  final CommunityService? communityService;

  @override
  State<CircleCheckinScreen> createState() => _CircleCheckinScreenState();
}

class _CircleCheckinScreenState extends State<CircleCheckinScreen> {
  late final CommunityService _communityService;
  final _noteController = TextEditingController();

  CircleLocation _location = CircleLocation.library;
  CheckinVisibility _visibility = CheckinVisibility.nobody;
  String? _selectedCrewId;
  bool _ghostMode = false;
  int _hours = 2;

  CircleCheckin? _myCheckin;
  List<CircleCheckin> _circle = const [];
  List<CheckinJoinPing> _pings = const [];
  List<CrewSummary> _crews = const [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _communityService = widget.communityService ?? const CommunityService();
    _communityService.changes.addListener(_refreshQuietly);
    _load();
  }

  @override
  void dispose() {
    _communityService.changes.removeListener(_refreshQuietly);
    _noteController.dispose();
    super.dispose();
  }

  void _refreshQuietly() {
    if (!mounted) return;
    _load(showSpinner: false);
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (showSpinner) setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _communityService.getMyCheckin(),
        _communityService.getCircleCheckins(),
        _communityService.getIncomingJoinPings(),
        _communityService.getMyCrews(),
      ]);
      if (!mounted) return;
      final mine = results[0] as CircleCheckin?;
      setState(() {
        _myCheckin = mine;
        if (mine != null) {
          _location = mine.location;
          _visibility = mine.visibility;
          _selectedCrewId = mine.crewId;
          _ghostMode = mine.ghostMode;
          _noteController.text = mine.note ?? '';
        }
        _circle = results[1] as List<CircleCheckin>;
        _pings = results[2] as List<CheckinJoinPing>;
        _crews = (results[3] as List<CrewSummary>)
            .where((c) => !c.isInvited)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _saveCheckin() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    setState(() => _saving = true);
    try {
      await _communityService.upsertCheckin(
        location: _location,
        note: _noteController.text,
        visibility: _visibility,
        crewId: _visibility == CheckinVisibility.crew ? _selectedCrewId : null,
        ghostMode: _ghostMode,
        durationHours: _hours,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        _ghostMode || _visibility == CheckinVisibility.nobody
            ? 'Check-in saved privately'
            : 'Check-in shared with ${_visibility.label}',
      );
      _load(showSpinner: false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  Future<void> _clearCheckin() async {
    setState(() => _saving = true);
    try {
      await _communityService.clearMyCheckin();
      if (!mounted) return;
      _noteController.clear();
      setState(() {
        _myCheckin = null;
        _saving = false;
      });
      showAppSnackBar(context, 'Check-in removed');
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  Future<void> _respondPing(String pingId, {required bool accept}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _communityService.respondJoinPing(pingId, accept: accept);
      if (!mounted) return;
      showAppSnackBar(
        context,
        accept ? 'Check-in ping accepted!' : 'Check-in ping declined.',
      );
      await _load(showSpinner: false);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LiquidScaffold(
      appBar: liquidAppBar(
        context,
        title: const Text('Circle Check-in'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                child: ResponsiveCenter(
                  maxWidth: 680,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Privacy-first manual check-in',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'No GPS tracking. Visibility defaults to Nobody until you share.',
                              style: textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Ghost Mode (hide my check-in)'),
                              value: _ghostMode,
                              onChanged: (v) => setState(() => _ghostMode = v),
                            ),
                            Text('Select zone', style: textTheme.labelLarge),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final loc in CircleLocation.values)
                                  PillChip(
                                    label: loc.label,
                                    emoji: loc.emoji,
                                    isSelected: _location == loc,
                                    onTap: () =>
                                        setState(() => _location = loc),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _noteController,
                              maxLength: 100,
                              decoration: const InputDecoration(
                                labelText: 'Optional note',
                                hintText: '2nd floor near window desks',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('Who can see this', style: textTheme.labelLarge),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final v in CheckinVisibility.values)
                                  PillChip(
                                    label: v.label,
                                    isSelected: _visibility == v,
                                    onTap: () => setState(() => _visibility = v),
                                  ),
                              ],
                            ),
                            if (_visibility == CheckinVisibility.crew &&
                                _crews.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String?>(
                                initialValue: _selectedCrewId,
                                decoration: const InputDecoration(
                                  labelText: 'Select Crew',
                                ),
                                items: _crews
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c.id,
                                        child: Text('${c.avatarEmoji} ${c.name}'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedCrewId = v),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  'Expires in: $_hours hr(s)',
                                  style: textTheme.labelLarge,
                                ),
                                Expanded(
                                  child: Slider(
                                    value: _hours.toDouble(),
                                    min: 1,
                                    max: 6,
                                    divisions: 5,
                                    onChanged: (v) =>
                                        setState(() => _hours = v.round()),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: InkButton(
                                    label: _myCheckin == null
                                        ? 'Check in'
                                        : 'Update check-in',
                                    isLoading: _saving,
                                    onPressed: _saving ? null : _saveCheckin,
                                  ),
                                ),
                                if (_myCheckin != null) ...[
                                  const SizedBox(width: 10),
                                  OutlinedButton(
                                    onPressed: _saving ? null : _clearCheckin,
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_pings.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Join me? requests (${_pings.length})',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final ping in _pings)
                          GlassCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Text(
                                  ping.senderEmoji,
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ping.senderName,
                                        style: textTheme.titleSmall,
                                      ),
                                      Text(
                                        ping.message,
                                        style: textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: AppColors.error,
                                  ),
                                  onPressed: _saving
                                      ? null
                                      : () => _respondPing(
                                          ping.id,
                                          accept: false,
                                        ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.success,
                                  ),
                                  onPressed: _saving
                                      ? null
                                      : () => _respondPing(
                                          ping.id,
                                          accept: true,
                                        ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        'Your Circle on campus',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_circle.isEmpty)
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No shared check-ins from your buddies or crews right now.',
                            style: textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        for (final item in _circle)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Text(
                                    item.emojiAvatar,
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item.name} • ${item.location.emoji} ${item.location.label}',
                                          style: textTheme.titleSmall,
                                        ),
                                        if (item.note?.isNotEmpty == true)
                                          Text(
                                            item.note!,
                                            style: textTheme.bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                  FilledButton(
                                    onPressed: () async {
                                      try {
                                        await _communityService.sendJoinPing(
                                          item.userId,
                                        );
                                        if (!context.mounted) return;
                                        showAppSnackBar(
                                          context,
                                          'Sent "Join me?" to ${item.name}',
                                        );
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        showAppSnackBar(
                                          context,
                                          SupabaseErrorMapper.friendlyMessage(
                                            e,
                                          ),
                                          isError: true,
                                        );
                                      }
                                    },
                                    child: const Text('Join me?'),
                                  ),
                                ],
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
}
