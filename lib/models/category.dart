class RecipeCategory {
  final String id;
  final String name;

  RecipeCategory({
    required this.id,
    required this.name,
  });

  factory RecipeCategory.fromJson(Map<String, dynamic> json) {
    return RecipeCategory(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  RecipeCategory copyWith({
    String? id,
    String? name,
  }) {
    return RecipeCategory(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }
}