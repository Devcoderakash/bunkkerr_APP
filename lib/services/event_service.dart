import 'package:flutter/foundation.dart';

import '../models/event.dart';
import '../models/event_category.dart';
import 'community_service.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';

/// Contract for browsing, bookmarking, and registering for campus events.
// TODO: Replace with Supabase later
abstract interface class EventService {
  const factory EventService() = _EventServiceProxy;

  ValueListenable<int> get changes;

  Future<List<Event>> getEvents({EventCategory? category, String? query});
  Future<Event> getEventById(String id);
  Future<Event> registerForEvent(String id);
  Future<Event> cancelRegistration(String id);
  Future<Event> toggleSave(String id);
  Future<List<Event>> getMyEvents();
  void reset();
}

class _DummyEventService implements EventService {
  const _DummyEventService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final List<Event> _events = _buildInitialEvents();

  @override
  ValueListenable<int> get changes => _revision;

  static List<Event> _buildInitialEvents() {
    final now = DateTime.now();
    DateTime atDay(int daysAhead, int hour, [int minute = 0]) {
      final base = now.add(Duration(days: daysAhead));
      return DateTime(base.year, base.month, base.day, hour, minute);
    }

    return [
      Event(
        id: 'ev-1',
        title: 'Smart India Hackathon Prep Jam',
        description:
            'Team formation, problem statement brainstorming, and pitch deck review with past SIH winners. Bring your laptop and ideas!',
        category: EventCategory.hackathon,
        organizer: 'Coding Club',
        venue: 'Innovation Lab, Block B',
        dateTime: atDay(2, 16, 0),
        isOnline: false,
        isFree: true,
        price: 0,
        registeredCount: 84,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-2',
        title: 'Udaan \'26 Cultural Fest Night',
        description:
            'Indie bands, DJ set, food stalls, and glow-stick vibes all evening. Grab your squad and pull up!',
        category: EventCategory.fest,
        organizer: 'Student Council',
        venue: 'Main Campus Grounds',
        dateTime: atDay(5, 18, 30),
        isOnline: false,
        isFree: false,
        price: 199,
        registeredCount: 412,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-3',
        title: 'Flutter Zero-to-App Workshop',
        description:
            'Build and ship your first dark-mode Flutter UI in 2 hours. Beginners welcome, starter repo provided.',
        category: EventCategory.workshop,
        organizer: 'GDSC Campus',
        venue: 'Zoom Live',
        dateTime: atDay(3, 19, 0),
        isOnline: true,
        isFree: true,
        price: 0,
        registeredCount: 156,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-4',
        title: 'Women-in-Tech Chai & Code Meetup',
        description:
            'Safe, supportive hangout for female coders to share internship prep tips, resume reviews, and project collabs.',
        category: EventCategory.club,
        organizer: 'SheCodes Circle',
        venue: 'Seminar Hall 2',
        dateTime: atDay(4, 17, 0),
        isOnline: false,
        isFree: true,
        price: 0,
        registeredCount: 62,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: true,
      ),
      Event(
        id: 'ev-5',
        title: 'Inter-Hostel Box Cricket Cup',
        description:
            '6-a-side knockout box cricket under floodlights. Winning squad takes home the trophy + canteen vouchers!',
        category: EventCategory.sports,
        organizer: 'Sports Society',
        venue: 'Central Turf Arena',
        dateTime: atDay(7, 17, 30),
        isOnline: false,
        isFree: false,
        price: 150,
        registeredCount: 96,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-6',
        title: 'Midnight Open Mic & Poetry',
        description:
            'Standup, acoustic covers, shayari, and zero judgement. Sign up to perform or just vibe with hot chai.',
        category: EventCategory.club,
        organizer: 'Dramatics & Lit Club',
        venue: 'Amphitheatre',
        dateTime: atDay(9, 20, 0),
        isOnline: false,
        isFree: true,
        price: 0,
        registeredCount: 128,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-7',
        title: 'CodeSprint 3-Hour DSA Contest',
        description:
            'Rated campus coding contest with 6 algorithmic problems. Top 3 get internship referral fast-tracks!',
        category: EventCategory.hackathon,
        organizer: 'AlgoRhythm Club',
        venue: 'Discord & Codeforces',
        dateTime: atDay(11, 21, 0),
        isOnline: true,
        isFree: true,
        price: 0,
        registeredCount: 205,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-8',
        title: 'Figma & Gen Z UI Design Lab',
        description:
            'Learn gradients, glassmorphism, and micro-interactions from senior product designers.',
        category: EventCategory.workshop,
        organizer: 'Design Collective',
        venue: 'Studio Room 104',
        dateTime: atDay(14, 15, 30),
        isOnline: false,
        isFree: false,
        price: 99,
        registeredCount: 74,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-9',
        title: 'Girls-Only Self-Defence & Wellness Jam',
        description:
            'Practical self-defence drills, mindfulness, and smoothie bowls with certified trainers.',
        category: EventCategory.sports,
        organizer: 'WDC Campus',
        venue: 'Indoor Gym Court',
        dateTime: atDay(16, 16, 30),
        isOnline: false,
        isFree: true,
        price: 0,
        registeredCount: 53,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: true,
      ),
      Event(
        id: 'ev-10',
        title: 'Founder\'s Chai: Campus Startups 101',
        description:
            'Hear how 3 student founders built profitable products right from their hostel rooms.',
        category: EventCategory.other,
        organizer: 'E-Cell',
        venue: 'Google Meet',
        dateTime: atDay(20, 18, 0),
        isOnline: true,
        isFree: true,
        price: 0,
        registeredCount: 189,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
      Event(
        id: 'ev-11',
        title: 'Retro Bollywood & Indie Carnival',
        description:
            'Polaroid booth, retro dress code, live karaoke, and campus food pop-ups.',
        category: EventCategory.fest,
        organizer: 'Cultural Committee',
        venue: 'Old Quad Lawn',
        dateTime: atDay(25, 17, 0),
        isOnline: false,
        isFree: false,
        price: 149,
        registeredCount: 278,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
    ];
  }

  @override
  Future<List<Event>> getEvents({
    EventCategory? category,
    String? query,
  }) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final q = query?.trim().toLowerCase() ?? '';

    return _events.where((event) {
      if (category != null && event.category != category) return false;
      if (q.isNotEmpty) {
        final matchesTitle = event.title.toLowerCase().contains(q);
        final matchesOrganizer = event.organizer.toLowerCase().contains(q);
        if (!matchesTitle && !matchesOrganizer) return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<Event> getEventById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _events.firstWhere((event) => event.id == id);
  }

  @override
  Future<Event> registerForEvent(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final idx = _events.indexWhere((e) => e.id == id);
    if (idx == -1) throw StateError('Event not found');

    final current = _events[idx];
    if (current.isRegistered) return current;

    final updated = current.copyWith(
      isRegistered: true,
      registeredCount: current.registeredCount + 1,
    );
    _events[idx] = updated;
    _revision.value++;
    return updated;
  }

  @override
  Future<Event> cancelRegistration(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final idx = _events.indexWhere((e) => e.id == id);
    if (idx == -1) throw StateError('Event not found');

    final current = _events[idx];
    if (!current.isRegistered) return current;

    final updated = current.copyWith(
      isRegistered: false,
      registeredCount: (current.registeredCount - 1).clamp(0, 999999),
    );
    _events[idx] = updated;
    _revision.value++;
    return updated;
  }

  @override
  Future<Event> toggleSave(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = _events.indexWhere((e) => e.id == id);
    if (idx == -1) throw StateError('Event not found');

    final current = _events[idx];
    final updated = current.copyWith(isSaved: !current.isSaved);
    _events[idx] = updated;
    _revision.value++;
    return updated;
  }

  @override
  Future<List<Event>> getMyEvents() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _events.where((e) => e.isRegistered || e.isSaved).toList();
  }

  @override
  void reset() {
    _events
      ..clear()
      ..addAll(_buildInitialEvents());
    _revision.value++;
  }
}

class _EventServiceProxy implements EventService {
  const _EventServiceProxy();

  EventService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseEventService()
      : const _DummyEventService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  Future<List<Event>> getEvents({EventCategory? category, String? query}) =>
      _delegate.getEvents(category: category, query: query);

  @override
  Future<Event> getEventById(String id) => _delegate.getEventById(id);

  @override
  Future<Event> registerForEvent(String eventId) =>
      _delegate.registerForEvent(eventId);

  @override
  Future<Event> cancelRegistration(String eventId) =>
      _delegate.cancelRegistration(eventId);

  @override
  Future<Event> toggleSave(String eventId) => _delegate.toggleSave(eventId);

  @override
  Future<List<Event>> getMyEvents() => _delegate.getMyEvents();

  @override
  void reset() => _delegate.reset();
}

/// Live Supabase Postgres `events`, `event_registrations`, and `saved_events`.
class SupabaseEventService implements EventService {
  const SupabaseEventService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  static void resetCache() {
    _revision.value++;
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Future<List<Event>> getEvents({
    EventCategory? category,
    String? query,
  }) async {
    final uid = SupabaseConfig.currentUserId;
    var dbQuery = SupabaseConfig.client.from('events').select();
    if (category != null) {
      dbQuery = dbQuery.eq('category', category.name);
    }

    final eventRows = await dbQuery.order('date_time', ascending: true);

    final registeredIds = <String>{};
    final savedIds = <String>{};
    final realCountsById = <String, int>{};
    if (uid != null) {
      final regRows = await SupabaseConfig.client
          .from('event_registrations')
          .select('event_id')
          .eq('user_id', uid);
      registeredIds.addAll(regRows.map((r) => r['event_id'].toString()));

      final saveRows = await SupabaseConfig.client
          .from('saved_events')
          .select('event_id')
          .eq('user_id', uid);
      savedIds.addAll(saveRows.map((r) => r['event_id'].toString()));
    }
    try {
      final countRows = await SupabaseConfig.client.rpc('get_event_real_counts');
      if (countRows is List) {
        for (final raw in countRows) {
          if (raw is Map) {
            realCountsById[raw['event_id'].toString()] =
                (raw['real_count'] as num?)?.toInt() ?? 0;
          }
        }
      }
    } catch (_) {
      // Keep zero/stored count if RPC unavailable.
    }

    final q = query?.trim().toLowerCase() ?? '';
    final events = eventRows
        .map((row) {
          final id = row['id'].toString();
          final patchedRow = Map<String, dynamic>.from(row);
          if (realCountsById.containsKey(id)) {
            patchedRow['registered_count'] = realCountsById[id];
          }
          return SupabaseMappers.eventFromRow(
            patchedRow,
            isRegistered: registeredIds.contains(id),
            isSaved: savedIds.contains(id),
          );
        })
        .where((event) {
          if (q.isEmpty) return true;
          return event.title.toLowerCase().contains(q) ||
              event.organizer.toLowerCase().contains(q) ||
              event.venue.toLowerCase().contains(q) ||
              event.description.toLowerCase().contains(q);
        })
        .toList();

    final submitted = await const CommunityService()
        .getApprovedSubmittedEvents()
        .catchError((_) => const <Event>[]);
    final reminderKeys = await const CommunityService()
        .getMyReminderKeys()
        .catchError((_) => const <String>{});

    final merged = [
      for (final e in events)
        e.copyWith(hasReminder: reminderKeys.contains(e.id)),
      for (final s in submitted)
        if ((category == null || s.category == category) &&
            (q.isEmpty ||
                s.title.toLowerCase().contains(q) ||
                s.organizer.toLowerCase().contains(q) ||
                s.venue.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q)))
          s.copyWith(hasReminder: reminderKeys.contains(s.id)),
    ]..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return merged;
  }

  @override
  Future<Event> getEventById(String id) async {
    final uid = SupabaseConfig.currentUserId;
    final row = await SupabaseConfig.client
        .from('events')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) throw StateError('Event not found');

    var isRegistered = false;
    var isSaved = false;
    if (uid != null) {
      final reg = await SupabaseConfig.client
          .from('event_registrations')
          .select('event_id')
          .eq('event_id', id)
          .eq('user_id', uid)
          .maybeSingle();
      isRegistered = reg != null;

      final saved = await SupabaseConfig.client
          .from('saved_events')
          .select('event_id')
          .eq('event_id', id)
          .eq('user_id', uid)
          .maybeSingle();
      isSaved = saved != null;
    }

    final patchedRow = Map<String, dynamic>.from(row);
    try {
      final countRows = await SupabaseConfig.client.rpc('get_event_real_counts');
      if (countRows is List) {
        for (final raw in countRows) {
          if (raw is Map && raw['event_id'].toString() == id) {
            patchedRow['registered_count'] =
                (raw['real_count'] as num?)?.toInt() ?? 0;
            break;
          }
        }
      }
    } catch (_) {
      // Keep stored count if RPC unavailable.
    }

    return SupabaseMappers.eventFromRow(
      patchedRow,
      isRegistered: isRegistered,
      isSaved: isSaved,
    );
  }

  @override
  Future<Event> registerForEvent(String eventId) async {
    await SupabaseConfig.client.rpc(
      'register_for_event',
      params: <String, dynamic>{'p_event_id': eventId},
    );
    final updated = await getEventById(eventId);
    _revision.value++;
    return updated;
  }

  @override
  Future<Event> cancelRegistration(String eventId) async {
    await SupabaseConfig.client.rpc(
      'cancel_event_registration',
      params: <String, dynamic>{'p_event_id': eventId},
    );
    final updated = await getEventById(eventId);
    _revision.value++;
    return updated;
  }

  @override
  Future<Event> toggleSave(String eventId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('User must be signed in.');

    final existing = await SupabaseConfig.client
        .from('saved_events')
        .select('event_id')
        .eq('event_id', eventId)
        .eq('user_id', uid)
        .maybeSingle();

    if (existing != null) {
      await SupabaseConfig.client
          .from('saved_events')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', uid);
    } else {
      await SupabaseConfig.client.from('saved_events').insert(<String, dynamic>{
        'event_id': eventId,
        'user_id': uid,
      });
    }

    final updated = await getEventById(eventId);
    _revision.value++;
    return updated;
  }

  @override
  Future<List<Event>> getMyEvents() async {
    final all = await getEvents();
    return all.where((e) => e.isRegistered || e.isSaved).toList();
  }

  @override
  void reset() {
    resetCache();
  }
}
