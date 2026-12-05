import 'event_category.dart';

/// Represents a college event listed on Bunkkerrs.
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.organizer,
    required this.venue,
    required this.dateTime,
    required this.isOnline,
    required this.isFree,
    required this.price,
    required this.registeredCount,
    required this.isRegistered,
    required this.isSaved,
    required this.isGirlsOnly,
    this.registrationUrl,
    this.posterUrl,
    this.hasReminder = false,
  });

  final String id;
  final String title;
  final String description;
  final EventCategory category;
  final String organizer;
  final String venue;
  final DateTime dateTime;
  final bool isOnline;
  final bool isFree;
  final int price;
  final int registeredCount;
  final bool isRegistered;
  final bool isSaved;
  final bool isGirlsOnly;
  final String? registrationUrl;
  final String? posterUrl;
  final bool hasReminder;

  Event copyWith({
    String? id,
    String? title,
    String? description,
    EventCategory? category,
    String? organizer,
    String? venue,
    DateTime? dateTime,
    bool? isOnline,
    bool? isFree,
    int? price,
    int? registeredCount,
    bool? isRegistered,
    bool? isSaved,
    bool? isGirlsOnly,
    String? registrationUrl,
    String? posterUrl,
    bool? hasReminder,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      organizer: organizer ?? this.organizer,
      venue: venue ?? this.venue,
      dateTime: dateTime ?? this.dateTime,
      isOnline: isOnline ?? this.isOnline,
      isFree: isFree ?? this.isFree,
      price: price ?? this.price,
      registeredCount: registeredCount ?? this.registeredCount,
      isRegistered: isRegistered ?? this.isRegistered,
      isSaved: isSaved ?? this.isSaved,
      isGirlsOnly: isGirlsOnly ?? this.isGirlsOnly,
      registrationUrl: registrationUrl ?? this.registrationUrl,
      posterUrl: posterUrl ?? this.posterUrl,
      hasReminder: hasReminder ?? this.hasReminder,
    );
  }
}

/// Formats an [Event] DateTime into e.g. "Sat, 14 Dec • 5:00 PM".
String formatEventDateTime(DateTime dt) {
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
  final weekday = weekdays[dt.weekday - 1];
  final month = months[dt.month - 1];
  final hour24 = dt.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$weekday, ${dt.day} $month • $hour12:$minute $period';
}
