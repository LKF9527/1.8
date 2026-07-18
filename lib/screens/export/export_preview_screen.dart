import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/menu_provider.dart';
import '../../models/recipe.dart';
import '../../utils/constants.dart';

/// 导出预览页面 —— 展示生成的文本并可复制
class ExportPreviewScreen extends StatelessWidget {
  final String title;
  final String content;

  const ExportPreviewScreen({
    super.key,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: content));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('已复制到剪贴板，可粘贴到微信/备忘录等'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            tooltip: '复制全部',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          content,
          style: const TextStyle(
            fontSize: 14,
            height: 1.7,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}

/// 生成按分类导出的菜谱文本
String buildCategoryExport(RecipeProvider provider) {
  final categories = provider.categories;
  final allRecipes = provider.allRecipes;

  final buffer = StringBuffer();
  buffer.writeln('📖 家的味道 — 菜谱大全');
  buffer.writeln('导出时间：${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}');
  buffer.writeln('共 ${allRecipes.length} 道菜谱，${categories.length} 个分类');
  buffer.writeln('═' * 30);

  for (final cat in categories) {
    final recipes = allRecipes.where((r) => r.categoryId == cat.id).toList();

    buffer.writeln();
    buffer.writeln('📁 ${cat.name}（${recipes.length}道）');
    buffer.writeln('─' * 30);

    if (recipes.isEmpty) {
      buffer.writeln('  （暂无菜谱）');
      continue;
    }

    for (int i = 0; i < recipes.length; i++) {
      final r = recipes[i];
      buffer.writeln();
      buffer.writeln('${i + 1}. ${r.emoji} ${r.name}');
      buffer.writeln('   ${r.desc}');

      final ingNames = r.ingredients.map((e) => e.name).join('、');
      buffer.writeln('   食材：$ingNames');

      buffer.writeln('   步骤：');
      for (int j = 0; j < r.steps.length; j++) {
        buffer.writeln('     ${j + 1}. ${r.steps[j]}');
      }

      if (r.notes.isNotEmpty) {
        buffer.writeln('   💡 ${r.notes}');
      }
    }
  }

  buffer.writeln();
  buffer.writeln('═' * 30);
  buffer.writeln('— 来自「家的味道」App');
  return buffer.toString();
}

/// 生成某天菜单的导出文本
String buildDateMenuExport(DateTime date, MenuProvider menuProvider, RecipeProvider recipeProvider) {
  final weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  final weekday = weekdays[date.weekday - 1];
  final dateStr = DateFormat('yyyy-MM-dd').format(date);

  final recipeIds = menuProvider.getRecipesForDate(date);

  final buffer = StringBuffer();
  buffer.writeln('🍽️ 家的味道 — 菜单');
  buffer.writeln('日期：$dateStr $weekday');
  buffer.writeln('═' * 30);

  if (recipeIds.isEmpty) {
    buffer.writeln();
    buffer.writeln('📭 这天还没有安排菜单');
  } else {
    buffer.writeln();
    buffer.writeln('共 ${recipeIds.length} 道菜：');
    buffer.writeln();

    for (int i = 0; i < recipeIds.length; i++) {
      final recipe = recipeProvider.getRecipeById(recipeIds[i]);
      if (recipe == null) continue;

      buffer.writeln('${i + 1}. ${recipe.emoji} ${recipe.name}  [${recipe.desc}]');

      final ingNames = recipe.ingredients.map((e) => '${e.name}（${e.amount}）').join('、');
      buffer.writeln('   食材：$ingNames');

      buffer.writeln('   步骤：');
      for (int j = 0; j < recipe.steps.length; j++) {
        buffer.writeln('     ${j + 1}. ${recipe.steps[j]}');
      }

      if (recipe.notes.isNotEmpty) {
        buffer.writeln('   💡 ${recipe.notes}');
      }
      buffer.writeln();
    }
  }

  buffer.writeln('═' * 30);
  buffer.writeln('— 来自「家的味道」App');
  return buffer.toString();
}
