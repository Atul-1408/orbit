class Circle {
  const Circle({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String description;
  final String category;
  final DateTime createdAt;

  factory Circle.fromJson(Map<String, dynamic> json) {
    return Circle(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      category: json['category'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class CircleMessage {
  const CircleMessage({
    required this.id,
    required this.circleId,
    required this.content,
    required this.createdAt,
  });

  final int id;
  final int circleId;
  final String content;
  final DateTime createdAt;

  factory CircleMessage.fromJson(Map<String, dynamic> json) {
    return CircleMessage(
      id: json['id'],
      circleId: json['circle_id'],
      content: json['content'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
