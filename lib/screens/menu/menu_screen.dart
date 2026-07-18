import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/menu_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../models/recipe.dart';
import '../../utils/constants.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MenuProvider>().refresh();
      context.read<RecipeProvider>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('菜单'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 视图模式切换
          _buildModeSelector(),
          // 日期导航
          _buildDateNavigator(),
          // 内容
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildModeSelector() {
    return Consumer<MenuProvider>(
      builder: (context, provider, child) {
        return Container(
          color: AppConstants.primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: CalendarMode.values.map((mode) {
              final isSelected = provider.mode == mode;
              final labels = {CalendarMode.day: '日', CalendarMode.week: '周', CalendarMode.month: '月'};
              return Expanded(
                child: GestureDetector(
                  onTap: () => provider.setMode(mode),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        labels[mode] ?? '',
                        style: TextStyle(
                          color: isSelected ? AppConstants.primaryColor : Colors.white.withOpacity(0.8),
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildDateNavigator() {
    return Consumer<MenuProvider>(
      builder: (context, provider, child) {
        final date = provider.selectedDate;
        final now = DateTime.now();

        String title;
        switch (provider.mode) {
          case CalendarMode.day:
            title = '${date.year}年${date.month}月${date.day}日';
            break;
          case CalendarMode.week:
            final weekday = date.weekday;
            final monday = date.subtract(Duration(days: weekday - 1));
            final sunday = monday.add(const Duration(days: 6));
            title = '${monday.month}月${monday.day}日 - ${sunday.month}月${sunday.day}日';
            break;
          case CalendarMode.month:
            title = '${date.year}年${date.month}月';
            break;
        }

        return Container(
          color: AppConstants.primaryColor,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () => provider.previousPage(),
              ),
              GestureDetector(
                onTap: () => provider.selectToday(),
                child: Column(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (!_isTodaySelected(date, now))
                      TextButton(
                        onPressed: () => provider.selectToday(),
                        child: const Text('回到今天', style: TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: () => provider.nextPage(),
              ),
            ],
          ),
        );
      },
    );
  }

  bool _isTodaySelected(DateTime selected, DateTime now) {
    return selected.year == now.year &&
        selected.month == now.month &&
        selected.day == now.day;
  }

  Widget _buildContent() {
    return Consumer<MenuProvider>(
      builder: (context, menuProvider, child) {
        if (menuProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        switch (menuProvider.mode) {
          case CalendarMode.day:
            return _buildDayView(menuProvider);
          case CalendarMode.week:
            return _buildWeekView(menuProvider);
          case CalendarMode.month:
            return _buildMonthView(menuProvider);
        }
      },
    );
  }

  Widget _buildDayView(MenuProvider provider) {
    final dayView = provider.getDayView();
    final recipeIds = dayView.recipeIds;

    if (recipeIds.isEmpty) {
      return _buildEmptyDay(provider.selectedDate);
    }

    return _buildRecipeListForDate(recipeIds);
  }

  Widget _buildWeekView(MenuProvider provider) {
    final days = provider.getWeekView();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        return _buildWeekDayCard(day, provider);
      },
    );
  }

  Widget _buildWeekDayCard(CalendarDay day, MenuProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        side: day.isToday
            ? BorderSide(color: AppConstants.primaryColor, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => provider.selectDate(day.date),
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    day.weekdayString,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: day.isToday ? AppConstants.primaryColor : AppConstants.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    day.displayDate,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                  if (day.isToday) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('今天', style: TextStyle(color: Colors.white, fontSize: 11)),
                    ),
                  ],
                ],
              ),
              if (day.hasRecipes) ...[
                const Divider(height: 24),
                ...day.recipeIds.map((id) => _buildRecipeChip(id)),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('暂无菜谱', style: TextStyle(color: AppConstants.textSecondary, fontSize: 13)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthView(MenuProvider provider) {
    final days = provider.getMonthView();
    final weekdays = ['一', '二', '三', '四', '五', '六', '日'];

    return Column(
      children: [
        // 星期标题
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          color: AppConstants.surfaceVariant,
          child: Row(
            children: weekdays.map((day) {
              final isWeekend = day == '六' || day == '日';
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isWeekend ? AppConstants.errorColor : AppConstants.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        // 日期网格
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final day = days[index];
              return _buildMonthDayCell(day, provider);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMonthDayCell(CalendarDay day, MenuProvider provider) {
    final isCurrentMonth = day.isCurrentMonth;

    return GestureDetector(
      onTap: () {
        provider.selectDate(day.date);
        provider.setMode(CalendarMode.day);
      },
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: day.isSelected ? AppConstants.primaryContainer : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: day.isToday ? FontWeight.bold : FontWeight.normal,
                color: !isCurrentMonth
                    ? AppConstants.outlineColor
                    : day.isToday
                        ? AppConstants.primaryColor
                        : AppConstants.textPrimary,
              ),
            ),
            if (day.hasRecipes)
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppConstants.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDay(DateTime date) {
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant,
            size: 64,
            color: AppConstants.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            isToday ? '今天还没有安排菜单' : '这天还没有安排菜单',
            style: TextStyle(
              fontSize: 16,
              color: AppConstants.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '去菜谱页面选择菜谱添加到菜单',
            style: TextStyle(
              fontSize: 13,
              color: AppConstants.textSecondary.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeListForDate(List<String> recipeIds) {
    return Consumer<RecipeProvider>(
      builder: (context, recipeProvider, child) {
        final recipes = recipeIds
            .map((id) => recipeProvider.getRecipeById(id))
            .where((r) => r != null)
            .cast<Recipe>()
            .toList();

        if (recipes.isEmpty) {
          return _buildEmptyDay(context.read<MenuProvider>().selectedDate);
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: recipes.length,
          itemBuilder: (context, index) {
            final recipe = recipes[index];
            return Dismissible(
              key: Key('menu_${recipe.id}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                color: AppConstants.errorColor,
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              onDismissed: (_) {
                final menuProvider = context.read<MenuProvider>();
                menuProvider.removeRecipeFromDate(
                  recipe.id,
                  menuProvider.selectedDate,
                );
              },
              child: ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _parseColor(recipe.color),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(recipe.emoji, style: const TextStyle(fontSize: 24)),
                  ),
                ),
                title: Text(recipe.name),
                subtitle: Text(recipe.desc, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _navigateToDetail(recipe.id),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRecipeChip(String recipeId) {
    return Consumer<RecipeProvider>(
      builder: (context, provider, child) {
        final recipe = provider.getRecipeById(recipeId);
        if (recipe == null) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Text(recipe.emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  recipe.name,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              GestureDetector(
                onTap: () => _navigateToDetail(recipeId),
                child: Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppConstants.textSecondary,
                ),
              ),
            ],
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
        context.read<MenuProvider>().refresh();
        context.read<RecipeProvider>().refresh();
      }
    });
  }

  Color _parseColor(String colorString) {
    try {
      return Color(int.parse(colorString.replaceFirst('#', '0xFF')));
    } catch (e) {
      return AppConstants.categoryColors.values.first;
    }
  }
}
