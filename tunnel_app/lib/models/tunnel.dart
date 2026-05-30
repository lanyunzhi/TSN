class Tunnel {
  final String id;
  final String name;
  final DateTime? createdAt;

  Tunnel({
    required this.id,
    required this.name,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory Tunnel.fromMap(Map<String, dynamic> map) {
    return Tunnel(
      id: map['id'] as String,
      name: map['name'] as String,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : null,
    );
  }

  Tunnel copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
  }) {
    return Tunnel(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
