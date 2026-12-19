/// Writes [value] as UTC text that is always the same length.
///
/// The text has six fractional digits and ends with `Z`, for example
/// `2026-11-29T12:00:00.000123Z`. [DateTime.toIso8601String] leaves the
/// microseconds off when they are zero. A shorter string then sorts before
/// a longer one that happened later, so text order would not match time order.
///
/// Firestore shows this as plain text. Security rules cannot compare it with
/// `request.time`. This app does not need that comparison: the rules check
/// the role, the author and the status, not the clock.
String formatUtcTimestamp(DateTime value) {
  // toUtc shifts the clock to UTC so two phones in different zones store the
  // same text for the same moment.
  final DateTime utc = value.toUtc();
  final String year = utc.year.toString().padLeft(4, '0');
  final String month = utc.month.toString().padLeft(2, '0');
  final String day = utc.day.toString().padLeft(2, '0');
  final String hour = utc.hour.toString().padLeft(2, '0');
  final String minute = utc.minute.toString().padLeft(2, '0');
  final String second = utc.second.toString().padLeft(2, '0');
  // Six digits cover milliseconds and microseconds, including leading zeros.
  final String fraction = (utc.millisecond * 1000 + utc.microsecond)
      .toString()
      .padLeft(6, '0');
  return '$year-$month-${day}T$hour:$minute:$second.$fraction'
      'Z';
}

/// Reads text produced by [formatUtcTimestamp].
///
/// [DateTime.parse] also accepts the shorter form that omits microseconds,
/// so a document written before this format still loads.
DateTime parseUtcTimestamp(String value) {
  return DateTime.parse(value).toUtc();
}
