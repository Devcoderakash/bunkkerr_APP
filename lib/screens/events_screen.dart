import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/event.dart';
import '../models/event_category.dart';
import '../services/event_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/event_card.dart';
import '../widgets/notification_panel.dart';
import '../widgets/responsive_center.dart';
import 'event_detail_screen.dart';
import 'submit_event_screen.dart';

/// Displays campus events with search, category filters, and All/My toggle in English.
class EventsScreen extends StatefulWidget {
  const EventsScreen({
    super.key,
    required this.userListenable,
    this.eventService,
  });

  final ValueListenable<AppUser> userListenable;
  final EventService? eventService;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  late final EventService _eventService;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<Event> _events = const [];
  EventCategory? _selectedCategory;
  bool _showMyEvents = false;
  bool _isLoading = true;
  String? _errorMessage;

  bool get _isFemale =>
      widget.userListenable.value.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _eventService = widget.eventService ?? EventService();
    widget.userListenable.addListener(_onUserChanged);
    _eventService.changes.addListener(_onUserChanged);
    _loadEvents();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    widget.userListenable.removeListener(_onUserChanged);
    _eventService.changes.removeListener(_onUserChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _loadEvents(showSpinner: false);
    });
  }

  void _onUserChanged() {
    if (!mounted) return;
    _loadEvents(showSpinner: false);
  }

  Future<void> _loadEvents({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final rawEvents = _showMyEvents
          ? await _eventService.getMyEvents()
          : await _eventService.getEvents(
              category: _selectedCategory,
              query: _searchController.text,
            );

      final query = _searchController.text.trim().toLowerCase();
      final filtered = rawEvents.where((event) {
        if (event.isGirlsOnly && !_isFemale) return false;
        if (_showMyEvents) {
          if (_selectedCategory != null &&
              event.category != _selectedCategory) {
            return false;
          }
          if (query.isNotEmpty) {
            final inTitle = event.title.toLowerCase().contains(query);
            final inOrg = event.organizer.toLowerCase().contains(query);
            if (!inTitle && !inOrg) return false;
          }
        }
        return true;
      }).toList();

      if (!mounted) return;
      setState(() {
        _events = filtered;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.eventsLoadError;
      });
    }
  }

  Future<void> _handleBookmark(Event event) async {
    try {
      await _eventService.toggleSave(event.id);
      if (!mounted) return;
      _loadEvents(showSpinner: false);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.bookmarkError,
        isError: true,
        onRetry: () => _handleBookmark(event),
      );
    }
  }

  Future<void> _openEventDetail(Event event) async {
    await Navigator.of(context).push<Event>(
      MaterialPageRoute<Event>(
        builder: (_) => EventDetailScreen(
          event: event,
          eventService: _eventService,
          currentUser: widget.userListenable.value,
        ),
      ),
    );
    if (mounted) {
      _loadEvents(showSpinner: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                AppStrings.eventsTitle,
                                style: textTheme.headlineLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: context.chipTintBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                AppStrings.eventsListedCount(_events.length),
                                style: textTheme.bodySmall?.copyWith(
                                  color: context.chipTintFg,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.eventsSubtitle,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Submit event',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SubmitEventScreen(
                            currentUser: widget.userListenable.value,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                  NotificationBellButton(
                    size: 44,
                    onTap: () => showNotificationPanel(
                      context,
                      currentUser: widget.userListenable.value,
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 280.ms),
              const SizedBox(height: 16),

              GlassCard(
                padding: const EdgeInsets.all(4),
                borderRadius: BorderRadius.circular(999),
                child: Row(
                  children: [
                    _TabToggleButton(
                      label: AppStrings.allEventsTab,
                      isSelected: !_showMyEvents,
                      onTap: () {
                        if (!_showMyEvents) return;
                        HapticFeedback.selectionClick();
                        setState(() => _showMyEvents = false);
                        _loadEvents();
                      },
                    ),
                    _TabToggleButton(
                      label: AppStrings.myEventsTab,
                      isSelected: _showMyEvents,
                      onTap: () {
                        if (_showMyEvents) return;
                        HapticFeedback.selectionClick();
                        setState(() => _showMyEvents = true);
                        _loadEvents();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              GlassCard(
                padding: EdgeInsets.zero,
                borderRadius: BorderRadius.circular(999),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  cursorColor: context.accentColor,
                  style: textTheme.bodyLarge,
                  decoration: InputDecoration(
                    hintText: AppStrings.searchEventsHint,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: context.secondaryText,
                      size: 20,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: () {
                              _searchDebounce?.cancel();
                              _searchController.clear();
                              _loadEvents(showSpinner: false);
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              color: context.secondaryText,
                              size: 18,
                            ),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    PillChip(
                      label: AppStrings.allCategoryFilter,
                      icon: Icons.apps_rounded,
                      isSelected: _selectedCategory == null,
                      onTap: () {
                        setState(() => _selectedCategory = null);
                        _loadEvents();
                      },
                    ),
                    const SizedBox(width: 8),
                    for (final category in EventCategory.values) ...[
                      PillChip(
                        label: category.label,
                        emoji: category.emoji,
                        isSelected: _selectedCategory == category,
                        onTap: () {
                          setState(() => _selectedCategory = category);
                          _loadEvents();
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Expanded(child: _buildBody(textTheme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: AppTheme.bottomNavClearance),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => SkeletonBox(
          height: 196,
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
              onPressed: _loadEvents,
            ),
          ],
        ),
      );
    }

    if (_events.isEmpty) {
      final hasFilters =
          _selectedCategory != null || _searchController.text.trim().isNotEmpty;
      return RefreshIndicator(
        color: context.accentColor,
        backgroundColor: context.surfaceColor,
        onRefresh: () => _loadEvents(showSpinner: false),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppTheme.bottomNavClearance),
          children: [
            SizedBox(height: MediaQuery.sizeOf(context).height * 0.12),
            const Center(child: Mascot(mood: MascotMood.sleepy, size: 74)),
            const SizedBox(height: 16),
            Text(
              AppStrings.noFilteredEventsTitle,
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.noFilteredEventsSubtitle,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 16),
              Center(
                child: InkButton(
                  label: AppStrings.resetFilters,
                  expand: false,
                  onPressed: () {
                    _searchDebounce?.cancel();
                    _searchController.clear();
                    setState(() => _selectedCategory = null);
                    _loadEvents();
                  },
                ),
              ),
            ],
          ],
        ),
      );
    }

    final isWide = Breakpoints.isTabletOrLarger(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final gridExtent = 264.0 + (textScale - 1.0).clamp(0.0, 0.8) * 110.0;

    return RefreshIndicator(
      color: context.accentColor,
      backgroundColor: context.surfaceColor,
      onRefresh: () => _loadEvents(showSpinner: false),
      child: isWide
          ? GridView.builder(
              key: ValueKey<String>(
                'events_grid_${_showMyEvents}_${_selectedCategory?.name ?? 'all'}',
              ),
              padding: const EdgeInsets.only(
                bottom: AppTheme.bottomNavClearance,
              ),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: gridExtent,
              ),
              itemCount: _events.length,
              itemBuilder: (context, index) {
                final event = _events[index];
                return EventCard(
                  event: event,
                  onTap: () => _openEventDetail(event),
                  onBookmarkTap: () => _handleBookmark(event),
                );
              },
            )
          : ListView.separated(
              key: ValueKey<String>(
                'events_list_${_showMyEvents}_${_selectedCategory?.name ?? 'all'}',
              ),
              padding: const EdgeInsets.only(
                bottom: AppTheme.bottomNavClearance,
              ),
              itemCount: _events.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final event = _events[index];
                return EventCard(
                      event: event,
                      onTap: () => _openEventDetail(event),
                      onBookmarkTap: () => _handleBookmark(event),
                    )
                    .animate()
                    .fadeIn(delay: (45 * index).ms, duration: 280.ms)
                    .slideY(begin: 0.05, end: 0, duration: 280.ms);
              },
            ),
    );
  }
}

class _TabToggleButton extends StatelessWidget {
  const _TabToggleButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? context.inkBg : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isSelected ? context.onInkFg : context.secondaryText,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
