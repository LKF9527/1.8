import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/app_provider.dart';
import '../../providers/menu_provider.dart';
import '../../widgets/recipe_card.dart';
import '../../utils/constants.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    context.read<RecipeProvider>().setSearchKeyword(_searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('菜谱'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
            tooltip: '我的收藏',
          ),
        ],
      ),
      body: Column(
        children: [
          // 搜索栏
          _buildSearchBar(),
          // 分类标签
          _buildCategoryTabs(),
          // 菜谱列表
          Expanded(child: _buildRecipeList()),
        ],
      ),
      floatingActionButton: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          if (!appProvider.isOwner) return const SizedBox.shrink();
          return FloatingActionButton(
            onPressed: () async {
              final result = await Navigator.pushNamed(context, '/editor');
              if (result == true && mounted) {
                context.read<RecipeProvider>().refresh();
              }
            },
            backgroundColor: AppConstants.primaryColor,
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: AppConstants.primaryColor,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: '搜索菜谱...',
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
          prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.7)),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white),
                  onPressed: () => _searchController.clear(),
                )
              : null,
          filled: true,
          fillColor: Colors.white.withOpacity(0.15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Consumer<RecipeProvider>(
      builder: (context, provider, child) {
        final categories = provider.categories;
        if (categories.isEmpty) return const SizedBox.shrink();

        return Container(
          height: 56,
          color: AppConstants.primaryColor,
          child: Column(
            children: [
              Container(
                height: 1,
                color: Colors.white.withOpacity(0.1),
              ),
              Expanded(
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: categories.length + 1, // +1 for "全部"
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final isSelected = provider.selectedRecipeCategoryId.isEmpty;
                      return _buildCategoryChip(
                        '全部',
                        provider.allRecipes.length,
                        isSelected,
                        () => provider.selectRecipeCategory(''),
                      );
                    }
                    final cat = categories[index - 1];
                    final isSelected = cat.id == provider.selectedRecipeCategoryId;
                    final count = provider.getRecipeCountByRecipeCategory(cat.id);
                    return _buildCategoryChip(
                      cat.name,
                      count,
                      isSelected,
                      () => provider.selectRecipeCategory(cat.id),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryChip(
    String name,
    int count,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppConstants.animationFast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                style: TextStyle(
                  color: isSelected ? AppConstants.primaryColor : Colors.white,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppConstants.primaryColor.withOpacity(0.15)
                        : Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? AppConstants.primaryColor : Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeList() {
    return Consumer<RecipeProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.errorMessage != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: AppConstants.errorColor),
                const SizedBox(height: 12),
                Text(provider.errorMessage!),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => provider.refresh(),
                  child: const Text('重试'),
                ),
              ],
            ),
          );
        }

        final recipes = provider.recipes;
        if (recipes.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.restaurant_menu,
                  size: 64,
                  color: AppConstants.textSecondary.withOpacity(0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  provider.searchKeyword.isNotEmpty ? '没有找到匹配的菜谱' : '还没有菜谱',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppConstants.textSecondary,
                  ),
                ),
                if (provider.searchKeyword.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      provider.clearSearch();
                    },
                    child: const Text('清除搜索'),
                  ),
                ],
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => provider.refresh(),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: recipes.length,
            itemBuilder: (context, index) {
              final recipe = recipes[index];
              return RecipeCard(
                recipe: recipe,
                onTap: () => _navigateToDetail(recipe.id),
                onQuickAdd: () => _quickAddToMenu(recipe.id),
              );
            },
          ),
        );
      },
    );
  }

  void _navigateToDetail(String recipeId) {
    Navigator.pushNamed(
      context,
      '/detail',
      arguments: {'recipeId': recipeId},
    ).then((_) {
      if (mounted) {
        context.read<RecipeProvider>().refresh();
      }
    });
  }

  void _quickAddToMenu(String recipeId) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _QuickAddSheet(recipeId: recipeId),
    );
  }
}

/// 快速添加到菜单底部表单
class _QuickAddSheet extends StatelessWidget {
  final String recipeId;
  const _QuickAddSheet({required this.recipeId});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 拖拽指示条
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '添加到菜单',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          // 选项：今天
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _addToDate(recipeId, DateTime.now(), context);
              },
              icon: const Icon(Icons.today),
              label: const Text('今天'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 选项：选择日期
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  helpText: '选择菜单日期',
                  cancelText: '取消',
                  confirmText: '确定',
                );
                if (picked != null && context.mounted) {
                  _addToDate(recipeId, picked, context);
                }
              },
              icon: const Icon(Icons.calendar_month),
              label: const Text('选择日期'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _addToDate(String recipeId, DateTime date, BuildContext context) {
    final menuProvider = context.read<MenuProvider>();
    menuProvider.addRecipeToDate(recipeId, date).then((_) {
      if (context.mounted && menuProvider.errorMessage == null) {
        final now = DateTime.now();
        final isToday = date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
        final label = isToday
            ? '已添加到今天菜单'
            : '已添加到 ${date.month}月${date.day}日 菜单';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(label), duration: const Duration(seconds: 2)),
        );
      }
    }).catchError((_) {});
  }
}
