import 'package:shared/shared.dart';

/// The hours in which a provider may be asked to arrive, in Cairo.
const _firstHour = 7;
const _lastHour = 24;
const _usualLength = 2;

/// When the provider should arrive: whole hours of one day in Cairo.
class ArrivalWindow {
  /// [day] is a date without a time.
  const ArrivalWindow({
    required this.day,
    required this.startHour,
    required this.endHour,
  }) : assert(startHour < endHour);

  /// The next window that has not started, or tomorrow morning late at night.
  factory ArrivalWindow.next(DateTime now) {
    final today = cairoDay(now);
    final nextHour = toCairoTime(now).hour + 1;
    final startHour = nextHour < _firstHour ? _firstHour : nextHour;
    return startHour + _usualLength > _lastHour
        ? ArrivalWindow(
            day: DateTime.utc(today.year, today.month, today.day + 1),
            startHour: 10,
            endHour: 10 + _usualLength,
          )
        : ArrivalWindow(
            day: today,
            startHour: startHour,
            endHour: startHour + _usualLength,
          );
  }

  final DateTime day;
  final int startHour;

  /// 24 is midnight.
  final int endHour;

  DateTime get start => _at(startHour);

  DateTime get end => _at(endHour);

  DateTime _at(int hour) => fromCairoTime(day.year, day.month, day.day, hour);

  bool isOver(DateTime now) => !end.isAfter(now);

  /// Moves the end when it would not be after the start.
  ArrivalWindow withStart(int hour) => ArrivalWindow(
    day: day,
    startHour: hour,
    endHour: endHour > hour ? endHour : _endAfter(hour),
  );

  ArrivalWindow withEnd(int hour) =>
      ArrivalWindow(day: day, startHour: startHour, endHour: hour);

  /// Moves the hours when they have passed on [newDay].
  ArrivalWindow withDay(DateTime newDay, DateTime now) {
    final hours = startHours(newDay, now);
    final hour = startHour < hours.first ? hours.first : startHour;
    return ArrivalWindow(
      day: newDay,
      startHour: startHour,
      endHour: endHour,
    ).withStart(hour);
  }

  static int _endAfter(int hour) =>
      hour + _usualLength > _lastHour ? _lastHour : hour + _usualLength;

  /// The hours at which a window on [day] can start. The current hour is one
  /// of them, for "from now".
  static List<int> startHours(DateTime day, DateTime now) {
    final currentHour = day == cairoDay(now) ? toCairoTime(now).hour : 0;
    return [
      for (var hour = _firstHour; hour < _lastHour; hour++)
        if (hour >= currentHour) hour,
    ];
  }

  List<int> get endHours => [
    for (var hour = startHour + 1; hour <= _lastHour; hour++) hour,
  ];
}

/// The date in Cairo at [time], as midnight in UTC.
DateTime cairoDay(DateTime time) {
  final local = toCairoTime(time);
  return DateTime.utc(local.year, local.month, local.day);
}
