import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_time.dart';
import '../../core/layout/app_breakpoints.dart';
import '../../core/utils/time_utils.dart';
import '../../domain/entities/course_option.dart';
import '../../domain/entities/week_day.dart';

class ScheduleGrid extends StatefulWidget {
  const ScheduleGrid({
    super.key,
    required this.options,
  });

  final List<CourseOption> options;

  @override
  State<ScheduleGrid> createState() => _ScheduleGridState();
}

class _ScheduleGridState extends State<ScheduleGrid> {
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final isTablet = AppBreakpoints.isTablet(constraints.maxWidth);

        final hourHeight = isMobile ? 74.0 : (isTablet ? 72.0 : 82.0);
        final timeColumnWidth = isMobile ? 56.0 : 78.0;
        final minDayWidth = isMobile ? 112.0 : (isTablet ? 148.0 : 190.0);
        final availableDayWidth = (constraints.maxWidth - timeColumnWidth) / WeekDay.values.length;
        final dayColumnWidth = math.max(minDayWidth, availableDayWidth);
        final gridWidth = timeColumnWidth + (WeekDay.values.length * dayColumnWidth);
        final totalHeight = (AppTime.endHour - AppTime.startHour) * hourHeight;

        return Scrollbar(
          controller: _horizontalController,
          thumbVisibility: true,
          notificationPredicate: (notification) => notification.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            controller: _horizontalController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: gridWidth,
              child: Column(
                children: [
                  _HeaderRow(
                    timeColumnWidth: timeColumnWidth,
                    dayColumnWidth: dayColumnWidth,
                    compact: isMobile,
                  ),
                  Expanded(
                    child: Scrollbar(
                      controller: _verticalController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _verticalController,
                        child: SizedBox(
                          height: totalHeight,
                          child: _WeekColumns(
                            options: widget.options,
                            hourHeight: hourHeight,
                            timeColumnWidth: timeColumnWidth,
                            dayColumnWidth: dayColumnWidth,
                            compact: isMobile,
                          ),
                        ),
                      ),
                    ),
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

class ScheduleExportGrid extends StatelessWidget {
  const ScheduleExportGrid({super.key, required this.options});

  final List<CourseOption> options;

  static const double width = 1344;
  static const double height =
      2 * _padding + _HeaderRow.regularHeight + _weekHeight + _endLabelHeight;

  static const double _padding = 20;
  static const double _hourHeight = 88;
  static const double _timeColumnWidth = 74;
  static const double _endLabelHeight = 20;
  static const double _weekHeight =
      (AppTime.endHour - AppTime.startHour) * _hourHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lightTheme = theme.brightness == Brightness.light
        ? theme
        : ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: theme.colorScheme.primary,
            ),
            useMaterial3: theme.useMaterial3,
          );
    final dayColumnWidth =
        (width - 2 * _padding - _timeColumnWidth) / WeekDay.values.length;

    return SizedBox(
      width: width,
      height: height,
      child: Theme(
        data: lightTheme,
        child: MediaQuery.withNoTextScaling(
          child: Material(
            color: Colors.white,
            textStyle: lightTheme.textTheme.bodyMedium,
            child: Padding(
              padding: const EdgeInsets.all(_padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: lightTheme.dividerColor),
                        left: BorderSide(color: lightTheme.dividerColor),
                        right: BorderSide(color: lightTheme.dividerColor),
                      ),
                    ),
                    child: Column(
                      children: [
                        _HeaderRow(
                          timeColumnWidth: _timeColumnWidth,
                          dayColumnWidth: dayColumnWidth,
                          compact: false,
                        ),
                        SizedBox(
                          height: _weekHeight,
                          child: _WeekColumns(
                            options: options,
                            hourHeight: _hourHeight,
                            timeColumnWidth: _timeColumnWidth,
                            dayColumnWidth: dayColumnWidth,
                            compact: false,
                            forExport: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: _timeColumnWidth,
                    height: _endLabelHeight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${AppTime.endHour}:00',
                        textAlign: TextAlign.center,
                        style: lightTheme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekColumns extends StatelessWidget {
  const _WeekColumns({
    required this.options,
    required this.hourHeight,
    required this.timeColumnWidth,
    required this.dayColumnWidth,
    required this.compact,
    this.forExport = false,
  });

  final List<CourseOption> options;
  final double hourHeight;
  final double timeColumnWidth;
  final double dayColumnWidth;
  final bool compact;
  final bool forExport;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TimeColumn(
          hourHeight: hourHeight,
          width: timeColumnWidth,
          compact: compact,
        ),
        for (final day in WeekDay.values)
          _DayColumn(
            day: day,
            options: options,
            width: dayColumnWidth,
            hourHeight: hourHeight,
            compact: compact,
            forExport: forExport,
          ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.timeColumnWidth,
    required this.dayColumnWidth,
    required this.compact,
  });

  final double timeColumnWidth;
  final double dayColumnWidth;
  final bool compact;

  static const double regularHeight = 56;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: compact ? 44 : regularHeight,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: timeColumnWidth,
            child: Center(
              child: Text(
                'Hora',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
          ...WeekDay.values.map(
            (day) => Container(
              width: dayColumnWidth,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: Theme.of(context).dividerColor)),
              ),
              child: Text(
                compact ? day.shortLabel : day.label,
                style: (compact
                        ? Theme.of(context).textTheme.labelLarge
                        : Theme.of(context).textTheme.titleMedium)
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.hourHeight,
    required this.width,
    required this.compact,
  });

  final double hourHeight;
  final double width;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        children: List.generate(AppTime.endHour - AppTime.startHour, (index) {
          final hour = AppTime.startHour + index;
          return Container(
            height: hourHeight,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: Text(
              '${hour.toString().padLeft(2, '0')}:00',
              style: (compact
                  ? Theme.of(context).textTheme.labelSmall
                  : Theme.of(context).textTheme.labelLarge)
              ?.copyWith(fontWeight: FontWeight.w600),
            ),
          );
        }),
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.options,
    required this.width,
    required this.hourHeight,
    required this.compact,
    required this.forExport,
  });

  final WeekDay day;
  final List<CourseOption> options;
  final double width;
  final double hourHeight;
  final bool compact;
  final bool forExport;

  @override
  Widget build(BuildContext context) {
    final daySessions = <_VisualClass>[];

    for (final option in options) {
      for (final session in option.sessions.where((session) => session.day == day)) {
        daySessions.add(
          _VisualClass(
            option: option,
            sessionStart: session.timeRange.start,
            sessionEnd: session.timeRange.end,
          ),
        );
      }
    }

    return Container(
      width: width,
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Stack(
        children: [
          Column(
            children: List.generate(AppTime.endHour - AppTime.startHour, (index) {
              return Container(
                height: hourHeight,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
                  ),
                ),
              );
            }),
          ),
          ...daySessions.map((visualClass) {
            final start = TimeUtils.parseTimeToMinutes(visualClass.sessionStart);
            final end = TimeUtils.parseTimeToMinutes(visualClass.sessionEnd);
            final top = ((start - AppTime.startMinutes) / 60) * hourHeight;
            final durationHeight = ((end - start) / 60) * hourHeight;
            final verticalGap = forExport ? math.min(4.0, durationHeight / 3) : 4.0;
            final height = forExport
                ? durationHeight - verticalGap
                : math.max(36.0, durationHeight - verticalGap);
            final horizontalInset = compact ? 4.0 : 8.0;

            return Positioned(
              left: horizontalInset,
              right: horizontalInset,
              top: top + verticalGap / 2,
              height: height,
              child: _ClassBlock(
                visualClass: visualClass,
                compact: compact,
                forExport: forExport,
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ClassBlock extends StatelessWidget {
  const _ClassBlock({
    required this.visualClass,
    required this.compact,
    required this.forExport,
  });

  final _VisualClass visualClass;
  final bool compact;
  final bool forExport;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(visualClass.option.subject, context);

    return Container(
      padding: forExport
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
          : EdgeInsets.all(compact ? 6 : 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color, width: 1.2),
        borderRadius: BorderRadius.circular(compact ? 10 : 12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : (compact ? 96.0 : 180.0);
          final availableHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : (compact ? 48.0 : 64.0);
          final spacious = !compact && availableWidth >= 180;
          final subjectSize = compact ? 14.5 : (spacious ? 19.0 : 17.0);
          final professorSize = compact ? 12.8 : (spacious ? 15.5 : 14.0);
          final detailSize = compact ? 12.4 : (spacious ? 14.5 : 13.2);
          final nrc = visualClass.option.nrc.trim();
          final timeLine = '${visualClass.sessionStart}-${visualClass.sessionEnd}';
          final nrcLine = nrc.isEmpty
              ? visualClass.option.section
              : 'NRC $nrc · ${visualClass.option.section}';
          final showProfessor = forExport || availableHeight >= (compact ? 44 : 48);
          final showSection = !forExport && !compact && availableHeight >= 82;

          if (forExport && availableHeight < 30) {
            return FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                '${visualClass.option.subject} · $nrcLine\n'
                '${visualClass.option.professor} · $timeLine',
                style: const TextStyle(fontSize: 12, height: 1.05),
              ),
            );
          }

          return FittedBox(
            alignment: Alignment.topLeft,
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: availableWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    visualClass.option.subject,
                    maxLines: forExport ? null : (compact ? 1 : 2),
                    overflow: forExport ? null : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: subjectSize,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    nrcLine,
                    maxLines: forExport ? null : 1,
                    overflow: forExport ? null : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: detailSize,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  if (showProfessor)
                    Text(
                      visualClass.option.professor,
                      maxLines: forExport ? null : (compact ? 1 : 2),
                      overflow: forExport ? null : TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: professorSize,
                        fontWeight: FontWeight.w600,
                        height: 1.05,
                      ),
                    ),
                  Text(
                    timeLine,
                    style: TextStyle(
                      fontSize: detailSize,
                      fontWeight: FontWeight.w600,
                      height: 1.05,
                    ),
                  ),
                  if (showSection && nrc.isEmpty)
                    Text(
                      visualClass.option.section,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: detailSize,
                        fontWeight: FontWeight.w600,
                        height: 1.05,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _colorFor(String value, BuildContext context) {
    final colors = <Color>[
      Colors.indigo,
      Colors.teal,
      Colors.deepOrange,
      Colors.purple,
      Colors.blueGrey,
      Colors.brown,
      Colors.green,
      Colors.pink,
    ];
    final index = value.hashCode.abs() % colors.length;
    return colors[index];
  }
}

class _VisualClass {
  const _VisualClass({
    required this.option,
    required this.sessionStart,
    required this.sessionEnd,
  });

  final CourseOption option;
  final String sessionStart;
  final String sessionEnd;
}
