class StudentModel {
  const StudentModel({
    this.fullName,
    this.collegeId,
    this.year,
    this.universityEmail,
    this.semester,
    this.department,
    this.password,
    this.coursesId,
    this.courses,
  });

  final String? fullName;
  final String? collegeId;
  final String? year;
  final String? universityEmail;
  final String? semester;
  final String? department;
  final String? password;

  /// Numeric course identifiers stored by Supabase as bigint values.
  final List<int>? coursesId;

  /// List of human-readable course names.
  final List<String>? courses;

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'college_id': collegeId,
      'year': year,
      'university_email': universityEmail,
      'semester': semester,
      'department': department,
      if (coursesId != null) 'courses_id': coursesId,
      if (courses != null) 'courses': courses,
    };
  }

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      fullName: json['full_name'] as String?,
      collegeId: json['college_id'] as String?,
      year: json['year'] as String?,
      universityEmail: (json['university_email'] ?? json['email']) as String?,
      semester: json['semester'] as String?,
      department: (json['department'] ?? json['major']) as String?,
      coursesId: (json['courses_id'] as List<dynamic>?)
          ?.whereType<num>()
          .map((e) => e.toInt())
          .toList(),
      courses: (json['courses'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );
  }

  /// Returns a new [StudentModel] with the given fields replaced.
  StudentModel copyWith({
    String? fullName,
    String? collegeId,
    String? year,
    String? universityEmail,
    String? semester,
    String? department,
    String? password,
    List<int>? coursesId,
    List<String>? courses,
  }) {
    return StudentModel(
      fullName: fullName ?? this.fullName,
      collegeId: collegeId ?? this.collegeId,
      year: year ?? this.year,
      universityEmail: universityEmail ?? this.universityEmail,
      semester: semester ?? this.semester,
      department: department ?? this.department,
      password: password ?? this.password,
      coursesId: coursesId ?? this.coursesId,
      courses: courses ?? this.courses,
    );
  }
}
