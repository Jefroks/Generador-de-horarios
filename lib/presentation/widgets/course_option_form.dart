import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/schedule_controller.dart';
import '../../core/utils/time_utils.dart';
import '../../domain/entities/course_program.dart';
import '../../domain/entities/week_day.dart';
import 'day_selector.dart';
import 'time_input_field.dart';

class CourseOptionForm extends StatefulWidget {
  const CourseOptionForm({
    super.key,
    this.defaultProgram = CourseProgram.unassigned,
    this.showHeading = true,
  });

  final CourseProgram defaultProgram;
  final bool showHeading;

  @override
  State<CourseOptionForm> createState() => _CourseOptionFormState();
}

class _CourseOptionFormState extends State<CourseOptionForm> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _professorController = TextEditingController();
  final _sectionController = TextEditingController();
  final _nrcController = TextEditingController();

  Set<WeekDay> _selectedDays = {WeekDay.monday};
  String _start = '07:00';
  String _end = '08:00';
  CourseProgram? _program;

  CourseProgram get _selectedProgram => _program ?? widget.defaultProgram;

  @override
  void dispose() {
    _subjectController.dispose();
    _professorController.dispose();
    _sectionController.dispose();
    _nrcController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 380;

        final form = Padding(
          padding: EdgeInsets.all(isNarrow ? 12 : 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showHeading) ...[
                  Text(
                    'Agregar profesor/materia',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                ],
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Carrera de la materia',
                    border: OutlineInputBorder(),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<CourseProgram>(
                      value: _selectedProgram,
                      isExpanded: true,
                      itemHeight: null,
                      items: [
                        for (final program in CourseProgram.values)
                          DropdownMenuItem(
                            value: program,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(program.label),
                            ),
                          ),
                      ],
                      onChanged: (program) =>
                          setState(() => _program = program),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _subjectController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Materia',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Ingresa la materia'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _professorController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Profesor',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Ingresa el profesor'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sectionController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Sección / grupo (opcional)',
                    hintText: 'Ej. OO4',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nrcController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'NRC',
                    hintText: 'Ej. 24671',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Días'),
                const SizedBox(height: 6),
                DaySelector(
                  selectedDays: _selectedDays,
                  onChanged: (days) => setState(() => _selectedDays = days),
                ),
                const SizedBox(height: 12),
                _TimeRangeInputs(
                  isNarrow: isNarrow,
                  start: _start,
                  end: _end,
                  onStartChanged: (value) => setState(() => _start = value),
                  onEndChanged: (value) => setState(() => _end = value),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Guardar opción'),
                    onPressed: _submit,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Las opciones de la misma materia y carrera aparecen juntas.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
        return widget.showHeading ? Card(child: form) : form;
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDays.isEmpty) {
      _showMessage('Selecciona al menos un día.');
      return;
    }

    if (!TimeUtils.isWithinBaseSchedule(_start, _end)) {
      _showMessage(
          'Usa horas dentro de 07:00 a 21:00 y revisa que inicio sea menor que fin.');
      return;
    }

    await context.read<ScheduleController>().addOption(
          subject: _subjectController.text,
          professor: _professorController.text,
          section: _sectionController.text,
          nrc: _nrcController.text,
          program: _selectedProgram,
          days: _selectedDays.toList(),
          start: _start,
          end: _end,
        );

    if (!mounted) return;

    _subjectController.clear();
    _professorController.clear();
    _sectionController.clear();
    _nrcController.clear();
    setState(() {
      _program = null;
      _selectedDays = {WeekDay.monday};
      _start = '07:00';
      _end = '08:00';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TimeRangeInputs extends StatelessWidget {
  const _TimeRangeInputs({
    required this.isNarrow,
    required this.start,
    required this.end,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  final bool isNarrow;
  final String start;
  final String end;
  final ValueChanged<String> onStartChanged;
  final ValueChanged<String> onEndChanged;

  @override
  Widget build(BuildContext context) {
    final startInput = TimeInputField(
      label: 'Inicio',
      value: start,
      onChanged: onStartChanged,
    );
    final endInput = TimeInputField(
      label: 'Fin',
      value: end,
      onChanged: onEndChanged,
    );

    if (isNarrow) {
      return Column(
        children: [
          startInput,
          const SizedBox(height: 12),
          endInput,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: startInput),
        const SizedBox(width: 12),
        Expanded(child: endInput),
      ],
    );
  }
}
