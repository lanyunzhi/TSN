class FacilityType {
  final String id;
  final String name;

  FacilityType({
    required this.id,
    required this.name,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
    };
  }

  factory FacilityType.fromMap(Map<String, dynamic> map) {
    return FacilityType(
      id: map['id'] as String,
      name: map['name'] as String,
    );
  }
}