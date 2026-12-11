class AuthUser {
  final String id;
  final String name;
  final String email;
  final String grade;
  final DateTime createdAt;

  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.grade,
    required this.createdAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final email = json['email'];
    final grade = json['grade'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        name is! String ||
        email is! String ||
        grade is! String ||
        createdAt is! String) {
      throw const FormatException('Invalid student profile.');
    }
    return AuthUser(
      id: id,
      name: name,
      email: email,
      grade: grade,
      createdAt: DateTime.parse(createdAt),
    );
  }
}
