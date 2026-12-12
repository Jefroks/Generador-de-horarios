import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../../application/schedule_controller.dart';
import '../../core/layout/app_breakpoints.dart';
import '../../core/utils/png_download.dart';
import '../../domain/entities/course_option.dart';
import '../../domain/entities/course_program.dart';
import '../widgets/combination_bar.dart';
import '../widgets/course_option_form.dart';
import '../widgets/course_option_tile.dart';
import '../widgets/free_time_summary.dart';
import '../widgets/schedule_grid.dart';

class SchedulePlannerPage extends StatefulWidget {
  const SchedulePlannerPage({super.key});

  @override
  State<SchedulePlannerPage> createState() => _SchedulePlannerPageState();
}

class _SchedulePlannerPageState extends State<SchedulePlannerPage> {
  final _imageBoundaryKey = GlobalKey();
  int _selectedMobileTab = 0;
  bool _isDesktopSidePanelCollapsed = false;
  CourseProgram? _programFilter;
  List<CourseOption>? _imageOptions;

  void _toggleSidePanel() {
    setState(
        () => _isDesktopSidePanelCollapsed = !_isDesktopSidePanelCollapsed);
  }

  Future<void> _downloadSchedule(ScheduleController controller) async {
    if (_imageOptions != null || controller.validCombinations.isEmpty) return;

    final combination = controller.selectedCombinationIndex + 1;
    setState(() => _imageOptions = List.of(controller.activeSchedule));

    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      final boundary = _imageBoundaryKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      try {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) throw StateError('No se generó el PNG.');
        if (!mounted) return;
        downloadPng(
          png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          'horario-opcion-$combination.png',
        );
      } finally {
        image.dispose();
      }
    } catch (error) {
      debugPrint('Error al descargar el horario: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo descargar la imagen. Intenta de nuevo.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _imageOptions = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ScheduleController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = AppBreakpoints.isDesktop(constraints.maxWidth);
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final imageOptions = _imageOptions;
        final downloadLabel =
            imageOptions == null ? 'Descargar imagen' : 'Preparando imagen';
        final downloadIcon = imageOptions == null
            ? const Icon(Icons.download_outlined)
            : const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              );
        final canDownload = imageOptions == null &&
            !controller.isLoading &&
            controller.validCombinations.isNotEmpty;
        final onDownload =
            canDownload ? () => _downloadSchedule(controller) : null;
        final sidePanel = _SidePanel(
          controller: controller,
          programFilter: _programFilter,
          onProgramFilterChanged: (program) {
            if (_programFilter == program) return;
            setState(() => _programFilter = program);
            controller.clearSelection();
          },
          onCollapse: isDesktop ? _toggleSidePanel : null,
        );

        final scaffold = Scaffold(
          appBar: AppBar(
            title: Text(isMobile ? 'Horarios' : 'Generador visual de horarios'),
            actions: [
              if (isDesktop)
                TextButton.icon(
                  onPressed: onDownload,
                  icon: downloadIcon,
                  label: Text(downloadLabel),
                )
              else if (_selectedMobileTab == 0)
                IconButton(
                  onPressed: onDownload,
                  icon: downloadIcon,
                  tooltip: downloadLabel,
                ),
              Padding(
                padding: EdgeInsets.only(right: isMobile ? 8 : 16),
                child: Center(
                  child: Text(
                    isMobile
                        ? '${controller.validCombinations.length} válidas'
                        : '${controller.validCombinations.length} combinaciones válidas',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ),
            ],
          ),
          body: controller.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: isDesktop
                      ? _DesktopLayout(
                          controller: controller,
                          sidePanelCollapsed: _isDesktopSidePanelCollapsed,
                          onToggleSidePanel: _toggleSidePanel,
                          sidePanel: sidePanel,
                        )
                      : _MobileLayout(
                          controller: controller,
                          selectedTab: _selectedMobileTab,
                          sidePanel: sidePanel,
                        ),
                ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: _selectedMobileTab,
                  onDestinationSelected: (index) {
                    if (index == _selectedMobileTab) return;
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() => _selectedMobileTab = index);
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month),
                      label: 'Horario',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.tune_outlined),
                      selectedIcon: Icon(Icons.tune),
                      label: 'Opciones',
                    ),
                  ],
                ),
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            if (imageOptions != null)
              ExcludeSemantics(
                child: IgnorePointer(
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: ScheduleExportGrid.width,
                      maxWidth: ScheduleExportGrid.width,
                      minHeight: ScheduleExportGrid.height,
                      maxHeight: ScheduleExportGrid.height,
                      // El área de captura se pinta completa detrás del Scaffold.
                      child: RepaintBoundary(
                        key: _imageBoundaryKey,
                        child: ScheduleExportGrid(options: imageOptions),
                      ),
                    ),
                  ),
                ),
              ),
            scaffold,
          ],
        );
      },
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  const _DesktopLayout({
    required this.controller,
    required this.sidePanelCollapsed,
    required this.onToggleSidePanel,
    required this.sidePanel,
  });

  final ScheduleController controller;
  final bool sidePanelCollapsed;
  final VoidCallback onToggleSidePanel;
  final Widget sidePanel;

  static const double _expandedPanelWidth = 420;
  static const double _collapsedPanelWidth = 64;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOutCubic,
          width:
              sidePanelCollapsed ? _collapsedPanelWidth : _expandedPanelWidth,
          child: ClipRect(
            child: sidePanelCollapsed
                ? _CollapsedSidePanel(onExpand: onToggleSidePanel)
                : OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: _expandedPanelWidth,
                    maxWidth: _expandedPanelWidth,
                    child: sidePanel,
                  ),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: _ScheduleArea(controller: controller)),
      ],
    );
  }
}

class _CollapsedSidePanel extends StatelessWidget {
  const _CollapsedSidePanel({required this.onExpand});

  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.35,
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          IconButton.filledTonal(
            tooltip: 'Mostrar selección de profesores',
            icon: const Icon(Icons.chevron_right),
            onPressed: onExpand,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  'Selección de profesores',
                  maxLines: 1,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _MobileLayout extends StatelessWidget {
  const _MobileLayout({
    required this.controller,
    required this.selectedTab,
    required this.sidePanel,
  });

  final ScheduleController controller;
  final int selectedTab;
  final Widget sidePanel;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: selectedTab,
      sizing: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: selectedTab != 0,
          child: _ScheduleArea(controller: controller),
        ),
        ExcludeFocus(excluding: selectedTab != 1, child: sidePanel),
      ],
    );
  }
}

class _ScheduleArea extends StatelessWidget {
  const _ScheduleArea({required this.controller});

  final ScheduleController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CombinationBar(
          combinations: controller.validCombinations,
          selectedIndex: controller.selectedCombinationIndex,
          onSelected: controller.selectCombination,
        ),
        Expanded(
          child: ScheduleGrid(options: controller.activeSchedule),
        ),
      ],
    );
  }
}

class _SidePanel extends StatefulWidget {
  const _SidePanel({
    required this.controller,
    required this.programFilter,
    required this.onProgramFilterChanged,
    this.onCollapse,
  });

  final ScheduleController controller;
  final CourseProgram? programFilter;
  final ValueChanged<CourseProgram?> onProgramFilterChanged;
  final VoidCallback? onCollapse;

  @override
  State<_SidePanel> createState() => _SidePanelState();
}

class _SidePanelState extends State<_SidePanel> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final selectedProgram = widget.programFilter;
    final grouped = <CourseProgram, Map<String, List<CourseOption>>>{};
    for (final option in controller.options) {
      if (selectedProgram != null && option.program != selectedProgram) {
        continue;
      }
      final subjects = grouped.putIfAbsent(option.program, () => {});
      subjects.putIfAbsent(option.subject, () => []).add(option);
    }

    final theme = Theme.of(context);
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);
    final padding = isMobile ? 12.0 : 16.0;
    final form = CourseOptionForm(
      defaultProgram: selectedProgram ?? CourseProgram.unassigned,
      showHeading: !isMobile,
    );
    final freeTimeSummary = FreeTimeSummary(options: controller.activeSchedule);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(padding, padding, padding, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isMobile) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Selección de profesores',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (widget.onCollapse != null)
                      IconButton.filledTonal(
                        tooltip: 'Colapsar selección de profesores',
                        icon: const Icon(Icons.chevron_left),
                        onPressed: widget.onCollapse,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Carrera',
                  border: OutlineInputBorder(),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<CourseProgram>(
                    value: selectedProgram,
                    isExpanded: true,
                    itemHeight: null,
                    items: [
                      const DropdownMenuItem(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('Todas las carreras'),
                        ),
                      ),
                      for (final program in CourseProgram.values)
                        DropdownMenuItem(
                          value: program,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(program.label),
                          ),
                        ),
                    ],
                    onChanged: (program) {
                      if (_scrollController.hasClients) {
                        _scrollController.jumpTo(0);
                      }
                      widget.onProgramFilterChanged(program);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('professors-side-panel-list'),
            controller: _scrollController,
            padding: EdgeInsets.all(padding),
            children: [
              if (isMobile)
                Card(
                  child: ExpansionTile(
                    key: const PageStorageKey<String>('manual-course-option'),
                    maintainState: true,
                    title: const Text('Agregar profesor/materia'),
                    children: [form],
                  ),
                )
              else ...[
                form,
                SizedBox(height: padding),
                freeTimeSummary,
              ],
              SizedBox(height: padding),
              Text('Profesores cargados', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (grouped.isEmpty) const Text('No hay materias en esta vista.'),
              for (final program
                  in CourseProgram.values.where(grouped.containsKey)) ...[
                if (selectedProgram == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                    child: Semantics(
                      header: true,
                      child: Text(program.label,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                for (final entry in grouped[program]!.entries)
                  Card(
                    key: ValueKey((program, entry.key)),
                    child: ExpansionTile(
                      key: PageStorageKey((program, entry.key)),
                      initiallyExpanded: !isMobile,
                      maintainState: true,
                      title: Text(entry.key),
                      children: [
                        for (final option in entry.value)
                          CourseOptionTile(
                            option: option,
                            selected: controller.selectedCandidateIds
                                .contains(option.id),
                            onChanged: (selected) =>
                                controller.toggleCandidate(option.id, selected),
                            onDelete: () => controller.deleteOption(option.id),
                          ),
                      ],
                    ),
                  ),
              ],
              if (isMobile) ...[
                SizedBox(height: padding),
                freeTimeSummary,
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}
