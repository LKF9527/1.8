import 'dart:convert';

class Menu {
  final String date; // 格式: "2026-07-17"
  final List<String> recipeIds; // 菜谱ID列表

  Menu({
    required this.date,
    required this.recipeIds,
  });

  factory Menu.fromJson(Map<String, dynamic> json) {
    // recipeIds在SQLite中存储为JSON字符串
    List<String> parseRecipeIds(dynamic value) {
      if (value is String) return (jsonDecode(value) as List<dynamic>).cast<String>();
      if (value is List) return value.cast<String>();
      return [];
    }

    return Menu(
      date: json['date'] as String,
      recipeIds: parseRecipeIds(json['recipeIds']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'recipeIds': jsonEncode(recipeIds),
    };
  }

  Menu copyWith({
    String? date,
    List<String>? recipeIds,
  }) {
    return Menu(
      date: date ?? this.date,
      recipeIds: recipeIds ?? this.recipeIds,
    );
  }

  // 添加菜谱
  Menu addRecipe(String recipeId) {
    if (recipeIds.contains(recipeId)) {
      return this;
    }
    return Menu(
      date: date,
      recipeIds: [...recipeIds, recipeId],
    );
  }

  // 移除菜谱
  Menu removeRecipe(String recipeId) {
    return Menu(
      date: date,
      recipeIds: recipeIds.where((id) => id != recipeId).toList(),
    );
  }

  // 清空当天菜单
  Menu clear() {
    return Menu(
      date: date,
      recipeIds: [],
    );
  }
}