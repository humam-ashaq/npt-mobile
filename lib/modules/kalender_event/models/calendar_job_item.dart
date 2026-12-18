import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';

enum CalendarJobSource {
  wo,
  usher,
}

enum CalendarJobFilter {
  all,
  wo,
  usher,
}

class CalendarJobItem {
  final CalendarJobSource source;
  final int refId;
  final String title;
  final String? subtitle;
  final DateTime date;
  final String rawDate;
  final String? timeLabel;

  const CalendarJobItem({
    required this.source,
    required this.refId,
    required this.title,
    this.subtitle,
    required this.date,
    required this.rawDate,
    this.timeLabel,
  });

  /// Builds a WO calendar item from `DbHelper.getCalendarWoAcaraRows()`.
  /// Returns `null` if `id` is missing or `tanggal_acara` cannot be parsed.
  static CalendarJobItem? fromWoAcaraRow(Map<String, dynamic> row) {
    final rawId = row['id'];
    final int? id = rawId is int ? rawId : (rawId is num ? rawId.toInt() : null);
    if (id == null) return null;

    final String rawDate = (row['tanggal_acara'] as String?)?.trim() ?? '';
    final DateTime? parsedDay = CalendarDateParser.tryParseToLocalDay(rawDate);
    if (parsedDay == null) return null;

    final String pria = (row['nama_pria'] as String?)?.trim() ?? '';
    final String wanita = (row['nama_wanita'] as String?)?.trim() ?? '';
    final String title;
    if (pria.isNotEmpty && wanita.isNotEmpty) {
      title = '$pria & $wanita';
    } else if (pria.isNotEmpty) {
      title = pria;
    } else if (wanita.isNotEmpty) {
      title = wanita;
    } else {
      title = 'Acara WO #$id';
    }

    final String rawTempat = (row['tempat_acara'] as String?)?.trim() ?? '';
    final String rawWaktu = (row['waktu_acara'] as String?)?.trim() ?? '';

    return CalendarJobItem(
      source: CalendarJobSource.wo,
      refId: id,
      title: title,
      subtitle: rawTempat.isNotEmpty ? rawTempat : null,
      date: parsedDay,
      rawDate: rawDate,
      timeLabel: rawWaktu.isNotEmpty ? rawWaktu : null,
    );
  }

  /// Builds an Usher calendar item from `UsherAcaraModel`.
  /// Returns `null` if `id` is missing or `tanggal` cannot be parsed.
  static CalendarJobItem? fromUsherAcara(UsherAcaraModel model) {
    final int? id = model.id;
    if (id == null) return null;

    final String rawDate = model.tanggal.trim();
    final DateTime? parsedDay = CalendarDateParser.tryParseToLocalDay(rawDate);
    if (parsedDay == null) return null;

    final String cleanTitle = model.namaKlien.trim();
    final String cleanTempat = model.tempat.trim();

    return CalendarJobItem(
      source: CalendarJobSource.usher,
      refId: id,
      title: cleanTitle.isNotEmpty ? cleanTitle : 'Acara Usher #$id',
      subtitle: cleanTempat.isNotEmpty ? cleanTempat : null,
      date: parsedDay,
      rawDate: rawDate,
      timeLabel: null,
    );
  }
}

class CalendarDateParser {
  CalendarDateParser._();

  static const Map<String, int> _monthLookup = {
    'jan': 1,
    'januari': 1,
    'january': 1,
    'feb': 2,
    'februari': 2,
    'february': 2,
    'mar': 3,
    'maret': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'juni': 6,
    'june': 6,
    'jul': 7,
    'juli': 7,
    'july': 7,
    'agu': 8,
    'ags': 8,
    'agt': 8,
    'agustus': 8,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'okt': 10,
    'oktober': 10,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'des': 12,
    'desember': 12,
    'dec': 12,
    'december': 12,
  };

  static const List<String> _indoDays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _indoShortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _indoFullMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static List<String> get indoShortMonths => _indoShortMonths;

  /// Normalizes any `DateTime` to midnight local time (`DateTime(y, m, d)`).
  static DateTime normalizeLocalDay(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  /// Exact integer calendar-day difference (`target - base`), immune to DST.
  static int calendarDayDiff(DateTime target, DateTime base) {
    final targetUtc = DateTime.utc(target.year, target.month, target.day);
    final baseUtc = DateTime.utc(base.year, base.month, base.day);
    return targetUtc.difference(baseUtc).inDays;
  }

  /// Formats a local date as Indonesian `'Sabtu, 20 Des 2026'`.
  static String formatIndoFullDay(DateTime d) {
    final weekdayName = _indoDays[(d.weekday - 1).clamp(0, 6)];
    final monthName = _indoShortMonths[(d.month - 1).clamp(0, 11)];
    return '$weekdayName, ${d.day} $monthName ${d.year}';
  }

  /// Formats month and year as Indonesian `'Desember 2026'`.
  static String formatIndoMonthYear(DateTime d) {
    final monthName = _indoFullMonths[(d.month - 1).clamp(0, 11)];
    return '$monthName ${d.year}';
  }

  /// Builds lowercase searchable date tokens covering Indonesian full/short
  /// weekday & month names plus `dd/MM/yyyy`, `dd-MM-yyyy`, and `yyyy-MM-dd`.
  static String buildSearchableDateTokens(DateTime d) {
    final weekday = _indoDays[(d.weekday - 1).clamp(0, 6)];
    final shortMonth = _indoShortMonths[(d.month - 1).clamp(0, 11)];
    final fullMonth = _indoFullMonths[(d.month - 1).clamp(0, 11)];
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();

    return [
      '$weekday, ${d.day} $fullMonth $yyyy',
      '$weekday, $dd $fullMonth $yyyy',
      '$weekday, ${d.day} $shortMonth $yyyy',
      '$weekday, $dd $shortMonth $yyyy',
      '$dd/$mm/$yyyy',
      '${d.day}/${d.month}/$yyyy',
      '$dd-$mm-$yyyy',
      '$yyyy-$mm-$dd',
    ].join(' ').toLowerCase();
  }

  /// Parses stored date strings from `acara.tanggal_acara` and `usher_acara.tanggal`
  /// into a normalized local `DateTime(year, month, day)` without 1-day UTC shifts.
  static DateTime? tryParseToLocalDay(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // 1. Date-only ISO `yyyy-MM-dd` or `yyyy/MM/dd` (extract Y/M/D directly so
    // timezone offsets never shift a calendar date by 1 day).
    final dateOnlyIso = RegExp(
      r'^(\d{4})[\-\/](\d{1,2})[\-\/](\d{1,2})$',
    ).firstMatch(trimmed);
    if (dateOnlyIso != null) {
      final y = int.tryParse(dateOnlyIso.group(1)!);
      final m = int.tryParse(dateOnlyIso.group(2)!);
      final d = int.tryParse(dateOnlyIso.group(3)!);
      return _validatedLocalDay(y, m, d);
    }

    // 2. Full ISO-8601 timestamp (e.g. `2026-09-20T00:00:00.000` from UsherAcaraPage
    // or UTC `...Z`). Convert UTC instants to `.toLocal()` before taking Y/M/D.
    if (trimmed.contains('T') || RegExp(r'^\d{4}-\d{2}-\d{2}\s').hasMatch(trimmed)) {
      final isoParsed = DateTime.tryParse(trimmed);
      if (isoParsed != null) {
        final localDt = isoParsed.isUtc ? isoParsed.toLocal() : isoParsed;
        return DateTime(localDt.year, localDt.month, localDt.day);
      }
    }

    // Strip optional leading weekday name (e.g. "Sabtu, 20 Sep 2026")
    final withoutWeekday = trimmed.replaceFirst(
      RegExp(
        r"^(?:senin|selasa|rabu|kamis|jumat|jum'at|sabtu|minggu|monday|tuesday|wednesday|thursday|friday|saturday|sunday|mon|tue|wed|thu|fri|sat|sun)[,\s]+",
        caseSensitive: false,
      ),
      '',
    ).trim();

    // 3. Indonesian / English `d MMM yyyy` or `dd MMMM yyyy` (e.g. `20 Sep 2026`, `08 Agustus 2026`)
    final namedMonthMatch = RegExp(
      r'^(\d{1,2})[\s\-\/]+([A-Za-z\.]+)[\s\-\/]+(\d{4})$',
    ).firstMatch(withoutWeekday);
    if (namedMonthMatch != null) {
      final d = int.tryParse(namedMonthMatch.group(1)!);
      final monthToken = namedMonthMatch
          .group(2)!
          .replaceAll('.', '')
          .toLowerCase();
      final y = int.tryParse(namedMonthMatch.group(3)!);
      final m = _monthLookup[monthToken];
      final valid = _validatedLocalDay(y, m, d);
      if (valid != null) return valid;
    }

    // 4. Numeric `dd-MM-yyyy` or `dd/MM/yyyy`
    final dmyNumeric = RegExp(
      r'^(\d{1,2})[\-\/](\d{1,2})[\-\/](\d{4})$',
    ).firstMatch(withoutWeekday);
    if (dmyNumeric != null) {
      final d = int.tryParse(dmyNumeric.group(1)!);
      final m = int.tryParse(dmyNumeric.group(2)!);
      final y = int.tryParse(dmyNumeric.group(3)!);
      final valid = _validatedLocalDay(y, m, d);
      if (valid != null) return valid;
    }

    // 5. Fallback DateTime.tryParse
    final fallback = DateTime.tryParse(withoutWeekday);
    if (fallback != null) {
      final localDt = fallback.isUtc ? fallback.toLocal() : fallback;
      return DateTime(localDt.year, localDt.month, localDt.day);
    }

    return null;
  }

  static DateTime? _validatedLocalDay(int? year, int? month, int? day) {
    if (year == null || month == null || day == null) return null;
    if (year < 1900 || year > 2200 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) {
      return null;
    }
    return dt;
  }
}
