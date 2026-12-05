import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../models/engagement_models.dart';
import '../services/engagement_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';

/// Sunday Weekly Recap built strictly from real database records + shareable card copy.
class WeeklyRecapScreen extends StatefulWidget {
  const WeeklyRecapScreen({
    super.key,
    required this.currentUser,
    this.engagementService = const EngagementService(),
  });

  final AppUser currentUser;
  final EngagementService engagementService;

  @override
  State<WeeklyRecapScreen> createState() => _WeeklyRecapScreenState();
}

class _WeeklyRecapScreenState extends State<WeeklyRecapScreen> {
  bool _loading = true;
  String? _error;
  WeeklyRecapData? _recap;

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
      final data = await widget.engagementService.getWeeklyRecap();
      if (!mounted) return;
      setState(() {
        _recap = data;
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

  Future<void> _shareSummary(WeeklyRecapData recap) async {
    final summary =
        '${recap.titleEmoji} ${widget.currentUser.name} — Bunkkerrs Weekly Recap (${recap.campusTitle})\n'
        '• Stories: ${recap.storiesPosted} | Plans joined: ${recap.plansJoined} | Hosted: ${recap.plansHosted}\n'
        '• Events: ${recap.eventsAttended} | New connections: ${recap.newConnections} | Kudos: ${recap.kudosReceived}\n'
        '• Vibe streak: ${recap.vibeStreak}d | Aura earned this week: +${recap.auraEarned}';
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    showAppSnackBar(context, 'Weekly recap copied to clipboard — ready to share!');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Weekly Recap'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 640,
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
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_recap != null) _buildRecapCard(context, textTheme, _recap!),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildRecapCard(BuildContext context, TextTheme textTheme, WeeklyRecapData recap) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4C1D95), Color(0xFF6D28D9), Color(0xFFBE185D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusBento),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(recap.titleEmoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUNDAY WEEKLY RECAP',
                      style: textTheme.labelSmall?.copyWith(color: Colors.white70),
                    ),
                    Text(
                      recap.campusTitle,
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!recap.hasAnyActivity)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No recorded activity this week yet — post a vibe, join a campus plan, or attend an event to build your next Sunday recap.',
                style: textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
              ),
            )
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                _RecapStatTile(label: 'Stories posted', value: '${recap.storiesPosted}'),
                _RecapStatTile(label: 'Plans joined', value: '${recap.plansJoined}'),
                _RecapStatTile(label: 'Plans hosted', value: '${recap.plansHosted}'),
                _RecapStatTile(label: 'Events attended', value: '${recap.eventsAttended}'),
                _RecapStatTile(label: 'New connections', value: '${recap.newConnections}'),
                _RecapStatTile(label: 'Kudos received', value: '${recap.kudosReceived}'),
                _RecapStatTile(label: 'Vibe streak', value: '${recap.vibeStreak} days'),
                _RecapStatTile(label: 'Aura earned', value: '+${recap.auraEarned}'),
              ],
            ),
          const SizedBox(height: 16),
          InkButton(
            label: 'Copy shareable recap card',
            trailingIcon: Icons.share_rounded,
            onPressed: () => _shareSummary(recap),
          ),
        ],
      ),
    );
  }
}

class _RecapStatTile extends StatelessWidget {
  const _RecapStatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(color: Colors.white70),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
