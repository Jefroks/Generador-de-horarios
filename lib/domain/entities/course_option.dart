import 'class_session.dart';
import 'course_program.dart';

class CourseOption {
  const CourseOption({
    required this.id,
    required this.subject,
    required this.professor,
    required this.section,
    required this.nrc,
    required this.sessions,
    this.program = CourseProgram.unassigned,
  });

  final String id;
  final String subject;
  final String professor;
  final String section;
  final String nrc;
  final List<ClassSession> sessions;
  final CourseProgram program;

  String get displayName {
    final nrcLabel = nrc.trim().isEmpty ? '' : ' · NRC $nrc';
    return '$subject · $professor · $section$nrcLabel';
  }
}
