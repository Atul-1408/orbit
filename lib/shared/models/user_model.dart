/// User model representing authenticated user
class UserModel {
  final int id;
  final String username;
  final String? email;
  final double growthScore;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.username,
    this.email,
    required this.growthScore,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      username: json['username'],
      email: json['email'],
      growthScore: (json['growth_score'] ?? 0.0).toDouble(),
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'growth_score': growthScore,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
