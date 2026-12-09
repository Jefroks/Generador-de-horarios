enum CourseProgram {
  computerScience(
      'computer-science', 'Ingeniería en Ciencias de la Computación'),
  businessAdministration(
      'business-administration', 'Administración de Empresas'),
  unassigned('unassigned', 'Sin carrera');

  const CourseProgram(this.key, this.label);

  final String key;
  final String label;

  static CourseProgram fromJson(Object? value) {
    return values.firstWhere(
      (program) => program.key == value,
      orElse: () => unassigned,
    );
  }
}
