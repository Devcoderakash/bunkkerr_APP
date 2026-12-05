import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/safety_models.dart';
import '../services/match_service.dart';
import '../services/safety_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Trusted-contact Safe Walk journey tracking and explicit-consent SOS emergency workflow.
class SafetyHubScreen extends StatefulWidget {
  const SafetyHubScreen({
    super.key,
    required this.currentUser,
    this.safetyService = const SafetyService(),
    this.initialTab = 0,
  });

  final AppUser currentUser;
  final SafetyService safetyService;
  final int initialTab;

  @override
  State<SafetyHubScreen> createState() => _SafetyHubScreenState();
}

class _SafetyHubScreenState extends State<SafetyHubScreen> {
  final _matchService = const MatchService();
  final _socialService = const SocialService();

  bool _loading = true;
  bool _busy = false;
  late int _tabIndex;
  SafeWalkState _walkState = const SafeWalkState();
  SosState _sosState = const SosState();
  List<({String id, String name})> _trustedPeers = const [];

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.safetyService.getSafeWalkState(),
        widget.safetyService.getSosState(),
        _matchService.getConnections().then<List<dynamic>>(
          (v) => v,
          onError: (_) => const <dynamic>[],
        ),
        _socialService.getFollowers(widget.currentUser.id).catchError(
          (_) => const <SocialUserSummary>[],
        ),
        _socialService.getFollowing(widget.currentUser.id).catchError(
          (_) => const <SocialUserSummary>[],
        ),
      ]);

      final peerMap = <String, String>{};
      for (final conn in (results[2] as List)) {
        if (conn.isConnected == true) {
          peerMap[conn.student.id] = conn.student.name;
        }
      }
      for (final f in (results[3] as List<SocialUserSummary>)) {
        peerMap[f.id] = f.name;
      }
      for (final f in (results[4] as List<SocialUserSummary>)) {
        peerMap[f.id] = f.name;
      }

      if (!mounted) return;
      setState(() {
        _walkState = results[0] as SafeWalkState;
        _sosState = results[1] as SosState;
        _trustedPeers = peerMap.entries
            .map((e) => (id: e.key, name: e.value))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  Future<void> _openStartSafeWalkDialog() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (_trustedPeers.isEmpty) {
      showAppSnackBar(
        context,
        'Connect with a trusted buddy or follower before starting Safe Walk.',
        isError: true,
      );
      return;
    }

    var selectedId = _trustedPeers.first.id;
    var etaMinutes = 20;
    final destCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: context.surfaceColor,
          title: const Text('Start Safe Walk'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedId,
                  decoration: const InputDecoration(labelText: 'Trusted buddy'),
                  items: _trustedPeers
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: destCtrl,
                  maxLength: 140,
                  decoration: const InputDecoration(
                    labelText: 'Destination',
                    hintText: 'Hostel Block B / Metro Gate 2',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: etaMinutes,
                  decoration: const InputDecoration(labelText: 'Expected arrival'),
                  items: const [10, 15, 20, 30, 45, 60, 90]
                      .map((m) => DropdownMenuItem(value: m, child: Text('In $m minutes')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => etaMinutes = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Start walk'),
            ),
          ],
        ),
      ),
    );
    final dest = destCtrl.text.trim();
    destCtrl.dispose();
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final peer = _trustedPeers.firstWhere((e) => e.id == selectedId);
      await widget.safetyService.startSafeWalk(
        trustedBuddyId: peer.id,
        trustedBuddyName: peer.name,
        destination: dest,
        etaMinutes: etaMinutes,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Safe Walk active — ${peer.name} was notified.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAddContactDialog() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: const Text('Add SOS Trusted Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Contact name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneCtrl,
              maxLength: 20,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number (optional)',
                hintText: '+91 98XXXXXXXX',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Save contact'),
          ),
        ],
      ),
    );
    final name = nameCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    nameCtrl.dispose();
    phoneCtrl.dispose();
    if (ok != true || name.length < 2) return;

    setState(() => _busy = true);
    try {
      await widget.safetyService.upsertTrustedContact(
        name: name,
        phone: phone.isEmpty ? null : phone,
      );
      if (!mounted) return;
      showAppSnackBar(context, '$name added to SOS trusted contacts.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmAndTriggerSos() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (_sosState.contacts.isEmpty) {
      showAppSnackBar(
        context,
        'Add at least one trusted contact before sending an SOS alert.',
        isError: true,
      );
      return;
    }

    var shareLocation = false;
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: context.surfaceColor,
          title: const Text('Confirm SOS Alert'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This notifies your configured trusted contacts on Bunkkerrs. '
                  'Bunkkerrs SOS does NOT dispatch police or ambulances — dial 112 in immediate emergencies.',
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: shareLocation,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Explicitly include last known location consent'),
                  onChanged: (v) => setDialogState(() => shareLocation = v ?? false),
                ),
                TextField(
                  controller: noteCtrl,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Short note (optional)',
                    hintText: 'Near Engineering Block gate',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Send SOS alert'),
            ),
          ],
        ),
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      final alertId = await widget.safetyService.triggerSosAlert(
        shareLocation: shareLocation,
        note: note,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        'SOS alert active. Tap "I am safe" or "Cancel false alarm" anytime.',
        onRetry: () => widget.safetyService.resolveSosAlert(alertId, status: 'cancelled'),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolveSos(String alertId, String status) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.safetyService.resolveSosAlert(alertId, status: status);
      if (!mounted) return;
      showAppSnackBar(
        context,
        status == 'cancelled'
            ? 'False alarm cancelled.'
            : 'SOS marked resolved — glad you are safe.',
      );
      await _load();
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
    return LiquidScaffold(
      appBar: liquidAppBar(
        context,
        title: const Text('Safety Hub'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment<int>(value: 0, label: Text('Safe Walk')),
                  ButtonSegment<int>(value: 1, label: Text('Trusted SOS')),
                ],
                selected: {_tabIndex},
                onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Emergency notice: Dial 112 (National Emergency) or Women Helpline 1091 or your campus security desk for urgent help. Safe Walk and SOS assist peer awareness only and are not guaranteed emergency dispatch services.',
                  style: textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _tabIndex == 0
                    ? _buildSafeWalkTab(context, textTheme)
                    : _buildSosTab(context, textTheme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSafeWalkTab(BuildContext context, TextTheme textTheme) {
    final activeWalk = _walkState.activeOwnWalk;
    return ListView(
      children: [
        if (activeWalk == null)
          InkButton(
            label: 'Start Safe Walk with trusted buddy',
            trailingIcon: Icons.directions_walk_rounded,
            onPressed: _busy ? null : _openStartSafeWalkDialog,
          )
        else
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Safe Walk',
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text('Buddy: ${activeWalk.peerName}'),
                Text('Destination: ${activeWalk.destination}'),
                Text('Check-in before: ${TimeOfDay.fromDateTime(activeWalk.expectedArrivalAt.toLocal()).format(context)}'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              await widget.safetyService.completeSafeWalk(activeWalk.id, 'arrived');
                              await _load();
                            },
                      child: const Text('I arrived safely'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              await widget.safetyService.completeSafeWalk(activeWalk.id, 'cancelled');
                              await _load();
                            },
                      child: const Text('Cancel walk'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        if (_walkState.watchingWalks.isNotEmpty) ...[
          Text('Friends You Are Watching', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          ..._walkState.watchingWalks.map(
            (w) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${w.peerEmoji} ${w.peerName} • ${w.status.label}',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text('Destination: ${w.destination}', style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (_walkState.myWalks.isNotEmpty) ...[
          Text('Recent Safe Walks', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          ..._walkState.myWalks.take(5).map(
            (w) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(w.destination, style: textTheme.titleSmall),
                          Text('${w.peerName} • ${w.status.label}', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSosTab(BuildContext context, TextTheme textTheme) {
    return ListView(
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Trusted SOS Contacts (${_sosState.contacts.length}/5)',
                      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _busy ? null : _openAddContactDialog,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (_sosState.contacts.isEmpty)
                Text('No trusted contacts yet. Add friends or family before activating SOS.', style: textTheme.bodySmall)
              else
                ..._sosState.contacts.map(
                  (c) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.contactName),
                    subtitle: c.contactPhone != null ? Text(c.contactPhone!) : null,
                    trailing: IconButton(
                      tooltip: 'Remove contact',
                      onPressed: _busy
                          ? null
                          : () async {
                              await widget.safetyService.removeTrustedContact(c.id);
                              await _load();
                            },
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: _busy ? null : _confirmAndTriggerSos,
          icon: const Icon(Icons.sos_rounded),
          label: const Text('Trigger SOS Alert'),
        ),
        if (_sosState.myAlerts.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Alert History', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          ..._sosState.myAlerts.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status: ${a.status.toUpperCase()}', style: textTheme.titleSmall),
                    Text(
                      a.shareLocation
                          ? 'Location permission granted • ${a.note}'
                          : 'Location NOT shared • ${a.note}',
                      style: textTheme.bodySmall,
                    ),
                    if (a.isActive) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _resolveSos(a.id, 'resolved'),
                            child: const Text('Mark resolved'),
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _resolveSos(a.id, 'cancelled'),
                            child: const Text('Accidental trigger (Cancel)'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
