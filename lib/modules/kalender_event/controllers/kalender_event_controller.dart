import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/sync/sync_service.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/kalender_event/models/calendar_job_item.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:table_calendar/table_calendar.dart';

class KalenderEventController extends GetxController {
  static final DateTime kFirstCalendarDay = DateTime(2020, 1, 1);
  static final DateTime kLastCalendarDay = DateTime(2035, 12, 31);

  static KalenderEventController ensureRegistered() {
    if (Get.isRegistered<KalenderEventController>()) {
      return Get.find<KalenderEventController>();
    }
    return Get.put(KalenderEventController(), permanent: true);
  }

  /// RBAC-ready visibility flag: when set to `false` in future role-based mode,
  /// WO `acara` rows and the `WO` filter chip are hidden cleanly.
  bool canViewWo = true;

  final RxBool isLoading = false.obs;
  final RxList<CalendarJobItem> allJobs = <CalendarJobItem>[].obs;

  final Rx<DateTime> focusedDay =
      clampCalendarDay(DateTime.now()).obs;
  final Rxn<DateTime> selectedDay = Rxn<DateTime>();
  final Rx<CalendarJobFilter> activeFilter = CalendarJobFilter.all.obs;
  final Rx<CalendarFormat> calendarFormat = CalendarFormat.month.obs;

  // Lightweight Event Search state
  final RxString searchQuery = ''.obs;
  final RxBool isSearchActive = false.obs;
  final TextEditingController searchController = TextEditingController();

  final List<Worker> _workers = <Worker>[];

  Map<DateTime, List<CalendarJobItem>> _cachedDayBuckets =
      const <DateTime, List<CalendarJobItem>>{};
  CalendarJobFilter? _cachedBucketFilter;
  int _cachedBucketRevision = -1;
  int _dataRevision = 0;

  static DateTime clampCalendarDay(DateTime day) {
    final normalized = CalendarDateParser.normalizeLocalDay(day);
    if (normalized.isBefore(kFirstCalendarDay)) return kFirstCalendarDay;
    if (normalized.isAfter(kLastCalendarDay)) return kLastCalendarDay;
    return normalized;
  }

  static bool isMonthInRange(int year, int month) {
    if (month < 1 || month > 12) return false;
    final monthStart = DateTime(year, month, 1);
    final monthEnd = month < 12
        ? DateTime(year, month + 1, 0)
        : DateTime(year, 12, 31);
    if (monthEnd.isBefore(kFirstCalendarDay)) return false;
    if (monthStart.isAfter(kLastCalendarDay)) return false;
    return true;
  }

  @override
  void onInit() {
    super.onInit();
    _attachReactiveListeners();
    refreshJobs();
  }

  @override
  void onClose() {
    for (final w in _workers) {
      w.dispose();
    }
    _workers.clear();
    searchController.dispose();
    super.onClose();
  }

  void _attachReactiveListeners() {
    if (Get.isRegistered<SyncController>()) {
      _workers.add(
        ever<int>(
          Get.find<SyncController>().syncRevision,
          (_) => refreshJobs(),
        ),
      );
    }
    if (Get.isRegistered<AcaraController>()) {
      _workers.add(
        ever<List<Map<String, dynamic>>>(
          Get.find<AcaraController>().acaraListJoined,
          (_) => refreshJobs(),
        ),
      );
    }
    if (Get.isRegistered<UsherAcaraController>()) {
      _workers.add(
        ever(
          Get.find<UsherAcaraController>().usherAcaraList,
          (_) => refreshJobs(),
        ),
      );
    }
  }

  Future<void> refreshJobs() async {
    isLoading.value = true;
    try {
      final loaded = <CalendarJobItem>[];

      if (canViewWo) {
        final woRows = await DbHelper.instance.getCalendarWoAcaraRows();
        for (final row in woRows) {
          final item = CalendarJobItem.fromWoAcaraRow(row);
          if (item != null) {
            loaded.add(item);
          }
        }
      }

      final usherRows = await DbHelper.instance.getUsherAcaraList();
      for (final usher in usherRows) {
        final item = CalendarJobItem.fromUsherAcara(usher);
        if (item != null) {
          loaded.add(item);
        }
      }

      loaded.sort(_compareJobsChronologically);
      _dataRevision++;
      _cachedBucketRevision = -1;
      allJobs.assignAll(loaded);
    } catch (e) {
      debugPrint('[KalenderEventController] Failed loading calendar jobs: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void setFilter(CalendarJobFilter filter) {
    if (!canViewWo && filter == CalendarJobFilter.wo) {
      activeFilter.value = CalendarJobFilter.usher;
      return;
    }
    activeFilter.value = filter;
  }

  void setCalendarFormat(CalendarFormat format) {
    calendarFormat.value = format;
  }

  void onDaySelected(DateTime tappedDay, DateTime newFocusedDay) {
    final normalizedTapped = clampCalendarDay(tappedDay);
    focusedDay.value = clampCalendarDay(newFocusedDay);

    final currentSelected = selectedDay.value;
    if (currentSelected != null && isSameDay(currentSelected, normalizedTapped)) {
      selectedDay.value = null;
    } else {
      selectedDay.value = normalizedTapped;
    }
  }

  void onPageChanged(DateTime newFocusedDay) {
    focusedDay.value = clampCalendarDay(newFocusedDay);
  }

  void clearSelectedDay() {
    selectedDay.value = null;
  }

  void jumpToToday() {
    final today = clampCalendarDay(DateTime.now());
    focusedDay.value = today;
  }

  /// Jumps `focusedDay` directly to `(year, month)` clamped strictly within
  /// `[kFirstCalendarDay, kLastCalendarDay]`. Clears `selectedDay` if it
  /// belonged to a different month so the list below is not stuck on an old date.
  void jumpToMonth(int year, int month) {
    final int safeMonth = month.clamp(1, 12);
    final DateTime target = clampCalendarDay(DateTime(year, safeMonth, 1));

    final DateTime? currentSelected = selectedDay.value;
    if (currentSelected != null &&
        (currentSelected.year != target.year ||
            currentSelected.month != target.month)) {
      selectedDay.value = null;
    }

    focusedDay.value = target;
  }

  /// Returns division job presence for `(year, month)` respecting `canViewWo`
  /// and `activeFilter` (used to render subtle dots inside the Month/Year Picker).
  ({bool hasWo, bool hasUsher, int total}) hasJobsInMonth(
    int year,
    int month,
  ) {
    bool hasWo = false;
    bool hasUsher = false;
    int total = 0;

    for (final job in filteredJobs) {
      if (job.date.year == year && job.date.month == month) {
        total++;
        if (job.source == CalendarJobSource.wo) {
          hasWo = true;
        } else {
          hasUsher = true;
        }
      }
    }

    return (hasWo: hasWo, hasUsher: hasUsher, total: total);
  }

  // --- Search Actions & Filtered Results ---

  void openSearch() {
    isSearchActive.value = true;
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
  }

  void clearSearchText() {
    searchController.clear();
    searchQuery.value = '';
  }

  void closeSearch() {
    searchController.clear();
    searchQuery.value = '';
    isSearchActive.value = false;
  }

  /// Closes search, jumps the calendar to `job.date` (clamped to calendar bounds),
  /// and selects `job.date` so its day cell and daily list highlight immediately.
  void jumpToJob(CalendarJobItem job) {
    closeSearch();
    final target = clampCalendarDay(job.date);
    focusedDay.value = target;
    selectedDay.value = target;
  }

  /// Case-insensitive multi-token search across `title`, `subtitle` (lokasi),
  /// `timeLabel`, and formatted Indonesian/numeric dates (respecting `canViewWo`
  /// and `activeFilter`).
  /// Sorted with nearest upcoming (`>= today`) ascending first, followed by
  /// past events descending (most recent past first).
  List<CalendarJobItem> get filteredSearchResults {
    final rawQuery = searchQuery.value.trim().toLowerCase();
    if (rawQuery.isEmpty) return const <CalendarJobItem>[];

    final tokens = rawQuery
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return const <CalendarJobItem>[];

    final today = CalendarDateParser.normalizeLocalDay(DateTime.now());
    final upcomingMatches = <CalendarJobItem>[];
    final pastMatches = <CalendarJobItem>[];

    for (final job in filteredJobs) {
      final divisionToken = job.source == CalendarJobSource.wo ? 'wo' : 'usher';
      final haystack = [
        job.title.toLowerCase(),
        (job.subtitle ?? '').toLowerCase(),
        (job.timeLabel ?? '').toLowerCase(),
        divisionToken,
        CalendarDateParser.buildSearchableDateTokens(job.date),
      ].join(' ');

      final bool allTokensMatch = tokens.every(haystack.contains);
      if (!allTokensMatch) continue;

      if (!job.date.isBefore(today)) {
        upcomingMatches.add(job);
      } else {
        pastMatches.add(job);
      }
    }

    upcomingMatches.sort(_compareJobsChronologically);
    pastMatches.sort((a, b) {
      final descDateCmp = b.date.compareTo(a.date);
      if (descDateCmp != 0) return descDateCmp;
      return _compareSameDayJobs(a, b);
    });

    return <CalendarJobItem>[
      ...upcomingMatches,
      ...pastMatches,
    ];
  }

  List<CalendarJobItem> get filteredJobs {
    final filter = (!canViewWo && activeFilter.value == CalendarJobFilter.wo)
        ? CalendarJobFilter.all
        : activeFilter.value;

    return allJobs.where((job) {
      if (!canViewWo && job.source == CalendarJobSource.wo) {
        return false;
      }
      switch (filter) {
        case CalendarJobFilter.all:
          return true;
        case CalendarJobFilter.wo:
          return job.source == CalendarJobSource.wo;
        case CalendarJobFilter.usher:
          return job.source == CalendarJobSource.usher;
      }
    }).toList(growable: false);
  }

  Map<DateTime, List<CalendarJobItem>> _ensureDayBuckets() {
    // Touch reactive observables so callers inside Obx track updates.
    final _ = allJobs.length;
    final currentFilter = activeFilter.value;

    if (_cachedBucketRevision == _dataRevision &&
        _cachedBucketFilter == currentFilter) {
      return _cachedDayBuckets;
    }

    final map = <DateTime, List<CalendarJobItem>>{};
    for (final job in filteredJobs) {
      final key = DateTime(job.date.year, job.date.month, job.date.day);
      map.putIfAbsent(key, () => <CalendarJobItem>[]).add(job);
    }
    for (final list in map.values) {
      list.sort(_compareSameDayJobs);
    }

    _cachedDayBuckets = map;
    _cachedBucketFilter = currentFilter;
    _cachedBucketRevision = _dataRevision;
    return map;
  }

  /// Returns filtered jobs for [day], sorted deterministically:
  /// WO first, then Usher, then timeLabel (if present), then title A–Z.
  List<CalendarJobItem> jobsForDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return _ensureDayBuckets()[key] ?? const <CalendarJobItem>[];
  }

  /// Filtered upcoming jobs (`date >= today`), sorted ascending by `date`,
  /// then WO before Usher, then timeLabel, then title A–Z.
  List<CalendarJobItem> get upcomingJobs {
    final today = CalendarDateParser.normalizeLocalDay(DateTime.now());
    final list = filteredJobs
        .where((job) => !job.date.isBefore(today))
        .toList();
    list.sort(_compareJobsChronologically);
    return list;
  }

  /// 1-line summary for the Home dashboard card, computed from ALL visible
  /// upcoming jobs (`>= today`, respecting `canViewWo`).
  String get homeSummaryText {
    final today = CalendarDateParser.normalizeLocalDay(DateTime.now());
    final visibleUpcoming = allJobs.where((job) {
      if (!canViewWo && job.source == CalendarJobSource.wo) return false;
      return !job.date.isBefore(today);
    }).toList()
      ..sort(_compareJobsChronologically);

    if (visibleUpcoming.isEmpty) {
      return canViewWo ? 'Lihat jadwal WO & Usher' : 'Lihat jadwal Usher';
    }

    final DateTime nearestDate = visibleUpcoming.first.date;
    final sameDayJobs = visibleUpcoming
        .where((j) => j.date == nearestDate)
        .toList(growable: false);

    final int diffDays = CalendarDateParser.calendarDayDiff(nearestDate, today);
    final String relLabel;
    if (diffDays <= 0) {
      relLabel = 'Hari Ini';
    } else if (diffDays == 1) {
      relLabel = 'Besok';
    } else {
      relLabel = 'H-$diffDays';
    }

    final String firstTitle = sameDayJobs.first.title;
    if (sameDayJobs.length == 1) {
      return 'Terdekat: $relLabel · $firstTitle';
    }
    return 'Terdekat: $relLabel · $firstTitle (+${sameDayJobs.length - 1} lainnya)';
  }

  static int _compareJobsChronologically(
    CalendarJobItem a,
    CalendarJobItem b,
  ) {
    final dateCmp = a.date.compareTo(b.date);
    if (dateCmp != 0) return dateCmp;
    return _compareSameDayJobs(a, b);
  }

  static int _compareSameDayJobs(
    CalendarJobItem a,
    CalendarJobItem b,
  ) {
    // WO before Usher
    final sourceCmp = a.source.index.compareTo(b.source.index);
    if (sourceCmp != 0) return sourceCmp;

    // Non-empty timeLabel first, ascending
    final aTime = (a.timeLabel ?? '').trim();
    final bTime = (b.timeLabel ?? '').trim();
    if (aTime.isNotEmpty && bTime.isNotEmpty) {
      final timeCmp = aTime.toLowerCase().compareTo(bTime.toLowerCase());
      if (timeCmp != 0) return timeCmp;
    } else if (aTime.isNotEmpty != bTime.isNotEmpty) {
      return aTime.isNotEmpty ? -1 : 1;
    }

    final titleCmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    if (titleCmp != 0) return titleCmp;

    return a.refId.compareTo(b.refId);
  }
}
