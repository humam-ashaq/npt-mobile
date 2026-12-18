import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/kalender_event/controllers/kalender_event_controller.dart';
import 'package:npt_mobile/modules/kalender_event/models/calendar_job_item.dart';
import 'package:table_calendar/table_calendar.dart';

class KalenderEventPage extends StatelessWidget {
  const KalenderEventPage({super.key});

  // Division Palette (NPT WO Navy vs Kasih Usher Maroon-Rose)
  static const Color woColor = Color(0xFF0F3D68);
  static const Color woSoftBg = Color(0xFFE8EFF7);
  static const Color usherColor = Color(0xFFA63446);
  static const Color usherSoftBg = Color(0xFFFBECEF);
  static const Color goldAccent = Color(0xFFEAC775);

  static bool _isMonthPickerOpen = false;

  Future<void> _showMonthYearPicker(
    BuildContext context,
    KalenderEventController controller,
    DateTime initialFocusedDay,
  ) async {
    if (_isMonthPickerOpen) return;
    _isMonthPickerOpen = true;
    FocusScope.of(context).unfocus();
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) => _MonthYearPickerSheet(
          controller: controller,
          initialFocusedDay: initialFocusedDay,
        ),
      );
    } finally {
      _isMonthPickerOpen = false;
    }
  }

  Future<void> _openJobDetail(
    BuildContext context,
    KalenderEventController controller,
    CalendarJobItem job,
  ) async {
    FocusScope.of(context).unfocus();
    if (job.source == CalendarJobSource.wo) {
      await Get.toNamed('/acara-detail', arguments: job.refId);
      await controller.refreshJobs();
      return;
    }

    final usherAcara = await DbHelper.instance.getUsherAcaraById(job.refId);
    if (usherAcara == null) {
      if (Get.overlayContext != null) {
        Get.snackbar(
          'Data Tidak Ditemukan',
          'Acara Usher ini sudah tidak tersedia.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      await controller.refreshJobs();
      return;
    }

    await Get.toNamed('/usher-tamu', arguments: usherAcara);
    await controller.refreshJobs();
  }

  @override
  Widget build(BuildContext context) {
    final controller = KalenderEventController.ensureRegistered();

    return Obx(() {
      final bool isSearchActive = controller.isSearchActive.value;
      final String rawQuery = controller.searchQuery.value;
      final bool hasActiveQuery =
          isSearchActive && rawQuery.trim().isNotEmpty;

      // Touch all reactive state upfront so Obx tracks every transition
      final DateTime focusedDay = controller.focusedDay.value;
      final DateTime? selectedDay = controller.selectedDay.value;
      final CalendarJobFilter activeFilter = controller.activeFilter.value;
      final CalendarFormat calFormat = controller.calendarFormat.value;
      final bool isLoading = controller.isLoading.value;
      final int _ = controller.allJobs.length;

      final List<CalendarJobItem> displayJobs = hasActiveQuery
          ? controller.filteredSearchResults
          : (selectedDay != null
              ? controller.jobsForDay(selectedDay)
              : controller.upcomingJobs);

      return PopScope(
        canPop: !isSearchActive,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && controller.isSearchActive.value) {
            FocusScope.of(context).unfocus();
            controller.closeSearch();
          }
        },
        child: Scaffold(
          backgroundColor: Colors.grey[50],
          appBar: _buildAppBar(
            context: context,
            controller: controller,
            isSearchActive: isSearchActive,
            hasQueryText: rawQuery.isNotEmpty,
          ),
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              FocusScope.of(context).unfocus();
              if (controller.isSearchActive.value &&
                  controller.searchQuery.value.trim().isEmpty) {
                controller.closeSearch();
              }
            },
            child: RefreshIndicator(
              color: woColor,
              onRefresh: controller.refreshJobs,
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // 1. Calendar + Mini Legend Card (kept mounted via Offstage
                  // during active search so TableCalendar's PageController state
                  // never unmounts or hits LateInitializationError).
                  SliverToBoxAdapter(
                    child: Offstage(
                      offstage: hasActiveQuery,
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            TableCalendar<CalendarJobItem>(
                              locale: 'id_ID',
                              firstDay:
                                  KalenderEventController.kFirstCalendarDay,
                              lastDay: KalenderEventController.kLastCalendarDay,
                              focusedDay: focusedDay,
                              calendarFormat: calFormat,
                              startingDayOfWeek: StartingDayOfWeek.monday,
                              pageAnimationEnabled: false,
                              availableGestures:
                                  AvailableGestures.horizontalSwipe,
                              availableCalendarFormats: const {
                                CalendarFormat.month: 'Bulan',
                                CalendarFormat.twoWeeks: '2 Minggu',
                                CalendarFormat.week: 'Minggu',
                              },
                              rowHeight: 60.0,
                              daysOfWeekHeight: 22.0,
                              eventLoader: controller.jobsForDay,
                              selectedDayPredicate: (day) =>
                                  isSameDay(selectedDay, day),
                              onDaySelected: controller.onDaySelected,
                              onPageChanged: controller.onPageChanged,
                              onFormatChanged: controller.setCalendarFormat,
                              onHeaderTapped: (day) => _showMonthYearPicker(
                                context,
                                controller,
                                day,
                              ),
                              headerStyle: HeaderStyle(
                                titleCentered: false,
                                formatButtonVisible: true,
                                formatButtonShowsNext: false,
                                headerPadding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                leftChevronPadding: const EdgeInsets.all(6),
                                rightChevronPadding: const EdgeInsets.all(6),
                                leftChevronMargin:
                                    const EdgeInsets.only(right: 2),
                                rightChevronMargin:
                                    const EdgeInsets.only(left: 2),
                                leftChevronIcon: const Icon(
                                  Icons.chevron_left_rounded,
                                  color: woColor,
                                ),
                                rightChevronIcon: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: woColor,
                                ),
                                formatButtonDecoration: BoxDecoration(
                                  color: woSoftBg,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                formatButtonPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                formatButtonTextStyle: const TextStyle(
                                  color: woColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              daysOfWeekStyle: DaysOfWeekStyle(
                                weekdayStyle: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                                weekendStyle: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              calendarStyle: CalendarStyle(
                                outsideDaysVisible: true,
                                canMarkersOverflow: false,
                                cellMargin: EdgeInsets.zero,
                                cellPadding: const EdgeInsets.only(top: 2.0),
                                cellAlignment: Alignment.topCenter,
                                markersAlignment: Alignment.topCenter,
                                tableBorder: TableBorder(
                                  horizontalInside: BorderSide(
                                    color: Colors.grey.shade100,
                                    width: 1.0,
                                  ),
                                ),
                              ),
                              calendarBuilders:
                                  CalendarBuilders<CalendarJobItem>(
                                headerTitleBuilder: (ctx, headerMonth) {
                                  final label =
                                      CalendarDateParser.formatIndoMonthYear(
                                    headerMonth,
                                  );
                                  return Align(
                                    alignment: Alignment.centerLeft,
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () => _showMonthYearPicker(
                                          ctx,
                                          controller,
                                          headerMonth,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  label,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: woColor,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(
                                                Icons
                                                    .keyboard_arrow_down_rounded,
                                                color: woColor,
                                                size: 22,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                defaultBuilder: (context, day, focused) =>
                                    _buildDayNumberCell(
                                  day: day,
                                  isSelected: false,
                                  isToday: false,
                                  isOutside: false,
                                ),
                                outsideBuilder: (context, day, focused) =>
                                    _buildDayNumberCell(
                                  day: day,
                                  isSelected: false,
                                  isToday: false,
                                  isOutside: true,
                                ),
                                disabledBuilder: (context, day, focused) =>
                                    _buildDayNumberCell(
                                  day: day,
                                  isSelected: false,
                                  isToday: false,
                                  isOutside: true,
                                ),
                                todayBuilder: (context, day, focused) =>
                                    _buildDayNumberCell(
                                  day: day,
                                  isSelected: false,
                                  isToday: true,
                                  isOutside: false,
                                ),
                                selectedBuilder: (context, day, focused) =>
                                    _buildDayNumberCell(
                                  day: day,
                                  isSelected: true,
                                  isToday: isSameDay(day, DateTime.now()),
                                  isOutside: false,
                                ),
                                markerBuilder: (context, day, events) =>
                                    _buildOptionAMarkers(
                                  events: events,
                                  canViewWo: controller.canViewWo,
                                ),
                              ),
                            ),
                            const Divider(height: 16),
                            // 2. Mini Legend Row
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 14,
                                runSpacing: 6,
                                children: [
                                  if (controller.canViewWo)
                                    _buildLegendItem(
                                      color: woColor,
                                      label: 'Job WO',
                                    ),
                                  _buildLegendItem(
                                    color: usherColor,
                                    label: 'Job Usher',
                                  ),
                                  Text(
                                    '•  Angka = lebih dari 1 job',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.grey.shade600,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Filter Chips Row (Semua | WO | Usher)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        hasActiveQuery ? 12 : 4,
                        14,
                        8,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _buildFilterChip(
                            label: 'Semua',
                            selected: activeFilter == CalendarJobFilter.all,
                            activeColor: woColor,
                            onTap: () =>
                                controller.setFilter(CalendarJobFilter.all),
                          ),
                          if (controller.canViewWo)
                            _buildFilterChip(
                              label: 'WO',
                              selected: activeFilter == CalendarJobFilter.wo,
                              activeColor: woColor,
                              onTap: () =>
                                  controller.setFilter(CalendarJobFilter.wo),
                            ),
                          _buildFilterChip(
                            label: 'Usher',
                            selected: activeFilter == CalendarJobFilter.usher,
                            activeColor: usherColor,
                            onTap: () =>
                                controller.setFilter(CalendarJobFilter.usher),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 4. Section Header (Search Mode vs Upcoming vs Selected Date)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                      child: hasActiveQuery
                          ? _buildSearchHeader(
                              count: displayJobs.length,
                              query: rawQuery.trim(),
                            )
                          : (selectedDay == null
                              ? _buildUpcomingHeader(displayJobs.length)
                              : _buildSelectedDayHeader(
                                  selectedDay: selectedDay,
                                  dayJobs: displayJobs,
                                  onReset: controller.clearSelectedDay,
                                )),
                    ),
                  ),

                  // 5. Job Cards List / Loading / Empty State
                  if (isLoading && displayJobs.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(color: woColor),
                        ),
                      ),
                    )
                  else if (displayJobs.isEmpty)
                    SliverToBoxAdapter(
                      child: hasActiveQuery
                          ? _buildSearchEmptyState(
                              query: rawQuery.trim(),
                              onClearSearch: controller.clearSearchText,
                            )
                          : _buildEmptyState(
                              isSelectedDateMode: selectedDay != null,
                              onResetSelectedDate: controller.clearSelectedDay,
                            ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final job = displayJobs[index];
                            return _buildJobCard(
                              job: job,
                              onTap: () =>
                                  _openJobDetail(context, controller, job),
                              onJumpToCalendar: hasActiveQuery
                                  ? () {
                                      FocusScope.of(context).unfocus();
                                      controller.jumpToJob(job);
                                    }
                                  : null,
                            );
                          },
                          childCount: displayJobs.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  PreferredSizeWidget _buildAppBar({
    required BuildContext context,
    required KalenderEventController controller,
    required bool isSearchActive,
    required bool hasQueryText,
  }) {
    if (isSearchActive) {
      return AppBar(
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: woColor),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: woColor),
          tooltip: 'Kembali ke Kalender',
          onPressed: () {
            FocusScope.of(context).unfocus();
            controller.closeSearch();
          },
        ),
        titleSpacing: 0,
        title: TextField(
          controller: controller.searchController,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: controller.updateSearchQuery,
          style: const TextStyle(
            fontSize: 15,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Cari acara, lokasi, atau bulan/tahun...',
            hintStyle: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.normal,
            ),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: woColor, height: 2),
        ),
        actions: [
          if (hasQueryText)
            IconButton(
              icon: Icon(
                Icons.backspace_outlined,
                size: 20,
                color: Colors.grey.shade700,
              ),
              tooltip: 'Hapus Kata Kunci',
              onPressed: controller.clearSearchText,
            ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: woColor),
            tooltip: 'Tutup Pencarian',
            onPressed: () {
              FocusScope.of(context).unfocus();
              controller.closeSearch();
            },
          ),
        ],
      );
    }

    return AppBar(
      title: const Text(
        'Kalender Event',
        style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
      ),
      backgroundColor: Colors.grey[50],
      elevation: 0,
      iconTheme: const IconThemeData(color: woColor),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: Container(color: woColor, height: 2),
      ),
      actions: [
        IconButton(
          onPressed: controller.openSearch,
          icon: const Icon(Icons.search_rounded, color: woColor),
          tooltip: 'Cari Acara',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: TextButton.icon(
            onPressed: controller.jumpToToday,
            icon: const Icon(Icons.today_rounded, size: 18, color: woColor),
            label: const Text(
              'Hari Ini',
              style: TextStyle(
                color: woColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            style: TextButton.styleFrom(
              backgroundColor: woSoftBg,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayNumberCell({
    required DateTime day,
    required bool isSelected,
    required bool isToday,
    required bool isOutside,
  }) {
    final bool isSunday = day.weekday == DateTime.sunday;

    Color textColor;
    BoxDecoration? circleDecoration;
    FontWeight fontWeight = FontWeight.w500;

    if (isSelected) {
      textColor = Colors.white;
      fontWeight = FontWeight.bold;
      circleDecoration = BoxDecoration(
        color: woColor,
        shape: BoxShape.circle,
        border: isToday ? Border.all(color: goldAccent, width: 1.8) : null,
      );
    } else if (isToday) {
      textColor = woColor;
      fontWeight = FontWeight.bold;
      circleDecoration = BoxDecoration(
        color: woSoftBg,
        shape: BoxShape.circle,
        border: Border.all(color: woColor, width: 1.3),
      );
    } else if (isOutside) {
      textColor = Colors.grey.shade400;
    } else if (isSunday) {
      textColor = Colors.red.shade700;
    } else {
      textColor = Colors.black87;
    }

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 2.0),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: circleDecoration,
          child: Text(
            '${day.day}',
            style: TextStyle(
              color: textColor,
              fontWeight: fontWeight,
              fontSize: 13.5,
            ),
          ),
        ),
      ),
    );
  }

  /// Option A Custom Marker Builder:
  /// - `count == 1`: compact circular dot in division color
  /// - `count >= 2`: compact pill badge (`●2`, `●3`) in division color
  /// - Both `woCount > 0` and `usherCount > 0` render side-by-side (`● ●`, `●2 ●`, `●2 ●2`).
  Widget? _buildOptionAMarkers({
    required List<CalendarJobItem> events,
    required bool canViewWo,
  }) {
    if (events.isEmpty) return null;

    int woCount = 0;
    int usherCount = 0;
    for (final e in events) {
      if (e.source == CalendarJobSource.wo) {
        if (canViewWo) woCount++;
      } else {
        usherCount++;
      }
    }

    if (woCount == 0 && usherCount == 0) return null;

    // Day number circle occupies y = 2..30 inside the 60px cell; placing the
    // marker at top: 32 hugs its own date (~2px below circle / ~9px below text)
    // while leaving 16-20px of clean whitespace before the row below.
    return Positioned(
      top: 32.0,
      left: 1,
      right: 1,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (woCount > 0)
                _buildDivisionMarkerBadge(count: woCount, color: woColor),
              if (woCount > 0 && usherCount > 0) const SizedBox(width: 2.5),
              if (usherCount > 0)
                _buildDivisionMarkerBadge(
                  count: usherCount,
                  color: usherColor,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivisionMarkerBadge({
    required int count,
    required Color color,
  }) {
    if (count == 1) {
      return Container(
        width: 7.5,
        height: 7.5,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.0),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 1.2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4.2,
            height: 4.2,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 1.8),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.5,
          height: 8.5,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? activeColor : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? activeColor : Colors.grey.shade300,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey.shade800,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchHeader({
    required int count,
    required String query,
  }) {
    return Row(
      children: [
        const Icon(Icons.manage_search_rounded, size: 20, color: woColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Hasil Pencarian "$query"',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: woColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: woSoftBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: woColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingHeader(int count) {
    return Row(
      children: [
        const Text(
          'Jadwal Terdekat',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: woColor,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: woSoftBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: woColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDayHeader({
    required DateTime selectedDay,
    required List<CalendarJobItem> dayJobs,
    required VoidCallback onReset,
  }) {
    final String dateText = CalendarDateParser.formatIndoFullDay(selectedDay);
    final int total = dayJobs.length;
    final int woCount =
        dayJobs.where((j) => j.source == CalendarJobSource.wo).length;
    final int usherCount =
        dayJobs.where((j) => j.source == CalendarJobSource.usher).length;

    String summaryText = dateText;
    if (total > 0) {
      final breakdownParts = <String>[
        if (woCount > 0) '$woCount WO',
        if (usherCount > 0) '$usherCount Usher',
      ];
      summaryText =
          '$dateText · $total job (${breakdownParts.join(', ')})';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            summaryText,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: woColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onReset,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: woSoftBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.upcoming_rounded, size: 14, color: woColor),
                SizedBox(width: 4),
                Text(
                  'Lihat terdekat',
                  style: TextStyle(
                    color: woColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJobCard({
    required CalendarJobItem job,
    required VoidCallback onTap,
    VoidCallback? onJumpToCalendar,
  }) {
    final bool isWo = job.source == CalendarJobSource.wo;
    final Color accentColor = isWo ? woColor : usherColor;
    final Color badgeBg = isWo ? woSoftBg : usherSoftBg;
    final String divisionLabel = isWo ? 'WO' : 'Usher';

    final DateTime today = CalendarDateParser.normalizeLocalDay(DateTime.now());
    final int diffDays = CalendarDateParser.calendarDayDiff(job.date, today);

    final String relLabel;
    final Color relBg;
    final Color relFg;
    if (diffDays == 0) {
      relLabel = 'Hari Ini';
      relBg = Colors.green.shade50;
      relFg = Colors.green.shade800;
    } else if (diffDays == 1) {
      relLabel = 'Besok';
      relBg = Colors.amber.shade50;
      relFg = Colors.amber.shade900;
    } else if (diffDays > 1) {
      relLabel = 'H-$diffDays';
      relBg = Colors.grey.shade100;
      relFg = Colors.grey.shade800;
    } else {
      relLabel = 'Selesai';
      relBg = Colors.grey.shade200;
      relFg = Colors.grey.shade600;
    }

    final String formattedDate = CalendarDateParser.formatIndoFullDay(job.date);
    final String dateAndTime =
        (job.timeLabel != null && job.timeLabel!.trim().isNotEmpty)
            ? '$formattedDate  •  ${job.timeLabel}'
            : formattedDate;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.14)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(12),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                divisionLabel,
                                style: TextStyle(
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: relBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                relLabel,
                                style: TextStyle(
                                  color: relFg,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            if (onJumpToCalendar != null) ...[
                              const SizedBox(width: 6),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Material(
                                      color: woSoftBg,
                                      borderRadius: BorderRadius.circular(14),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: onJumpToCalendar,
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.calendar_month_rounded,
                                                size: 13,
                                                color: woColor,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'Lihat di Kalender',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: woColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          job.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.event_outlined,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                dateAndTime,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (job.subtitle != null &&
                            job.subtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  job.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.grey.shade500,
                      size: 22,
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

  Widget _buildSearchEmptyState({
    required String query,
    required VoidCallback onClearSearch,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 40,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            'Tidak ditemukan acara untuk "$query".',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Coba kata kunci nama klien, lokasi, atau bulan/tahun lain.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onClearSearch,
            icon: const Icon(Icons.clear_rounded, size: 16),
            label: const Text('Reset Kata Kunci'),
            style: OutlinedButton.styleFrom(
              foregroundColor: woColor,
              side: const BorderSide(color: woColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required bool isSelectedDateMode,
    required VoidCallback onResetSelectedDate,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelectedDateMode
                ? Icons.event_busy_outlined
                : Icons.event_available_outlined,
            size: 40,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            isSelectedDateMode
                ? 'Tidak ada jadwal event pada tanggal ini.'
                : 'Belum ada jadwal event terdekat.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isSelectedDateMode
                ? 'Ketuk tanggal lain atau kembali ke daftar jadwal terdekat.'
                : 'Jadwal acara WO dan Digital Guestbook yang akan datang akan tampil di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade500,
            ),
          ),
          if (isSelectedDateMode) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onResetSelectedDate,
              icon: const Icon(Icons.upcoming_rounded, size: 16),
              label: const Text('Lihat Jadwal Terdekat'),
              style: OutlinedButton.styleFrom(
                foregroundColor: woColor,
                side: const BorderSide(color: woColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthYearPickerSheet extends StatefulWidget {
  final KalenderEventController controller;
  final DateTime initialFocusedDay;

  const _MonthYearPickerSheet({
    required this.controller,
    required this.initialFocusedDay,
  });

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  late int _pickerYear;
  bool _showYearGrid = false;

  int get _minYear => KalenderEventController.kFirstCalendarDay.year;
  int get _maxYear => KalenderEventController.kLastCalendarDay.year;

  @override
  void initState() {
    super.initState();
    _pickerYear = widget.initialFocusedDay.year.clamp(_minYear, _maxYear);
  }

  void _selectMonthAndClose(int year, int month) {
    widget.controller.jumpToMonth(year, month);
    Navigator.of(context).pop();
  }

  void _jumpToCurrentMonthAndClose() {
    final now = DateTime.now();
    widget.controller.jumpToMonth(now.year, now.month);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final DateTime focused = widget.controller.focusedDay.value;
    final List<String> shortMonths = CalendarDateParser.indoShortMonths;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            // Year Selector Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: _pickerYear > _minYear
                      ? () => setState(() => _pickerYear--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: KalenderEventPage.woColor,
                  disabledColor: Colors.grey.shade300,
                  tooltip: 'Tahun Sebelumnya',
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    setState(() {
                      _showYearGrid = !_showYearGrid;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: KalenderEventPage.woSoftBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_pickerYear',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: KalenderEventPage.woColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _showYearGrid
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: KalenderEventPage.woColor,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _pickerYear < _maxYear
                      ? () => setState(() => _pickerYear++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: KalenderEventPage.woColor,
                  disabledColor: Colors.grey.shade300,
                  tooltip: 'Tahun Berikutnya',
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (_showYearGrid)
              _buildYearGrid(nowYear: now.year)
            else
              _buildMonthGrid(
                shortMonths: shortMonths,
                focused: focused,
                now: now,
              ),

            const SizedBox(height: 16),

            // Bottom Quick Action: Bulan Ini
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _jumpToCurrentMonthAndClose,
                icon: const Icon(Icons.today_rounded, size: 18),
                label: Text(
                  'Bulan Ini (${CalendarDateParser.formatIndoMonthYear(now)})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: KalenderEventPage.woColor,
                  side: const BorderSide(color: KalenderEventPage.woColor),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYearGrid({required int nowYear}) {
    final years = <int>[
      for (int y = _minYear; y <= _maxYear; y++) y,
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 220),
      child: GridView.builder(
        shrinkWrap: true,
        itemCount: years.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.0,
        ),
        itemBuilder: (ctx, index) {
          final int y = years[index];
          final bool isSelectedYear = y == _pickerYear;
          final bool isRealCurrentYear = y == nowYear;

          return Material(
            color: isSelectedYear
                ? KalenderEventPage.woColor
                : (isRealCurrentYear
                    ? KalenderEventPage.woSoftBg
                    : Colors.grey.shade50),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                setState(() {
                  _pickerYear = y;
                  _showYearGrid = false;
                });
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelectedYear
                        ? KalenderEventPage.woColor
                        : (isRealCurrentYear
                            ? KalenderEventPage.woColor
                            : Colors.grey.shade200),
                  ),
                ),
                child: Text(
                  '$y',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isSelectedYear
                        ? Colors.white
                        : (isRealCurrentYear
                            ? KalenderEventPage.woColor
                            : Colors.black87),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthGrid({
    required List<String> shortMonths,
    required DateTime focused,
    required DateTime now,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 12,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.95,
      ),
      itemBuilder: (ctx, index) {
        final int month = index + 1;
        final bool isEnabled =
            KalenderEventController.isMonthInRange(_pickerYear, month);
        final bool isFocusedMonth =
            _pickerYear == focused.year && month == focused.month;
        final bool isCurrentMonth =
            _pickerYear == now.year && month == now.month;

        final availability = widget.controller.hasJobsInMonth(
          _pickerYear,
          month,
        );

        Color bgColor;
        Color textColor;
        Border border;

        if (!isEnabled) {
          bgColor = Colors.grey.shade100;
          textColor = Colors.grey.shade400;
          border = Border.all(color: Colors.grey.shade200);
        } else if (isFocusedMonth) {
          bgColor = KalenderEventPage.woColor;
          textColor = Colors.white;
          border = Border.all(
            color: isCurrentMonth
                ? KalenderEventPage.goldAccent
                : KalenderEventPage.woColor,
            width: isCurrentMonth ? 1.6 : 1.0,
          );
        } else if (isCurrentMonth) {
          bgColor = KalenderEventPage.woSoftBg;
          textColor = KalenderEventPage.woColor;
          border = Border.all(
            color: KalenderEventPage.woColor,
            width: 1.3,
          );
        } else {
          bgColor = Colors.grey.shade50;
          textColor = Colors.black87;
          border = Border.all(color: Colors.grey.shade200);
        }

        return Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isEnabled
                ? () => _selectMonthAndClose(_pickerYear, month)
                : null,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: border,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    shortMonths[index],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: (isFocusedMonth || isCurrentMonth)
                          ? FontWeight.bold
                          : FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 6.5,
                    child: (availability.hasWo || availability.hasUsher)
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (availability.hasWo)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isFocusedMonth
                                        ? KalenderEventPage.goldAccent
                                        : KalenderEventPage.woColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (availability.hasWo && availability.hasUsher)
                                const SizedBox(width: 3),
                              if (availability.hasUsher)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: KalenderEventPage.usherColor,
                                    shape: BoxShape.circle,
                                    border: isFocusedMonth
                                        ? Border.all(
                                            color: Colors.white,
                                            width: 0.9,
                                          )
                                        : null,
                                  ),
                                ),
                            ],
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
