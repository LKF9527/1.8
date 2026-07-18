import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/menu_provider.dart';
import '../../utils/constants.dart';
import '../export/export_preview_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('我的'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            children: [
              // 用户信息卡片
              _buildUserCard(provider),
              const SizedBox(height: AppConstants.paddingLarge),

              // 我的收藏
              _buildMenuItem(
                icon: Icons.favorite,
                color: AppConstants.errorColor,
                title: '我的收藏',
                subtitle: '查看收藏的菜谱',
                onTap: () {
                  Navigator.pushNamed(context, '/favorites');
                },
              ),

              // 角色切换
              _buildMenuItem(
                icon: Icons.swap_horiz,
                color: const Color(0xFF5B8FB4),
                title: '切换角色',
                subtitle: '当前: ${provider.user?.isOwner == true ? "群主" : "成员"}（演示）',
                trailing: Switch(
                  value: provider.isOwner,
                  activeColor: AppConstants.primaryColor,
                  onChanged: (_) => provider.toggleUserRole(),
                ),
              ),

              const SizedBox(height: AppConstants.paddingMedium),

              // 设置区域标题
              Text(
                '设置',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: AppConstants.paddingSmall),

              // 数据重置
              _buildMenuItem(
                icon: Icons.refresh,
                color: AppConstants.textSecondary,
                title: '重置数据',
                subtitle: '恢复为默认菜谱和设置',
                onTap: () => _confirmResetData(context),
              ),

              // 数据导出
              _buildMenuItem(
                icon: Icons.backup,
                color: const Color(0xFF5B8FB4),
                title: '数据导出',
                subtitle: '导出菜谱或菜单为文本',
                onTap: () => _showExportOptions(context),
              ),

              const SizedBox(height: AppConstants.paddingMedium),

              // 关于
              Text(
                '关于',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: AppConstants.paddingSmall),

              _buildMenuItem(
                icon: Icons.info_outline,
                color: AppConstants.textSecondary,
                title: '关于家的味道',
                subtitle: '版本 ${AppConstants.appVersion}',
                onTap: () => _showAboutDialog(context),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUserCard(AppProvider provider) {
    final user = provider.user;
    final avatarChar = user?.avatar ?? '?';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      ),
      color: AppConstants.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppConstants.primaryColor,
              child: Text(
                avatarChar,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? '未登录',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.home,
                        size: 14,
                        color: AppConstants.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        provider.familyName,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: provider.isOwner
                              ? AppConstants.primaryColor.withOpacity(0.1)
                              : const Color(0xFF5B8FB4).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          provider.isOwner ? '群主' : '成员',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: provider.isOwner
                                ? AppConstants.primaryColor
                                : const Color(0xFF5B8FB4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      color: AppConstants.cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        side: BorderSide(color: AppConstants.outlineColor.withOpacity(0.3)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: AppConstants.textSecondary)),
        trailing: trailing ?? Icon(Icons.chevron_right, color: AppConstants.textSecondary),
        onTap: onTap,
      ),
    );
  }

  void _showExportOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('导出类型', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            // 按分类导出
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  final content = buildCategoryExport(context.read<RecipeProvider>());
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ExportPreviewScreen(title: '菜谱大全', content: content),
                  ));
                },
                icon: const Icon(Icons.category),
                label: const Text('按分类导出全部菜谱'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 导出某天菜单
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    helpText: '选择要导出的菜单日期',
                    cancelText: '取消',
                    confirmText: '确定',
                  );
                  if (picked != null && context.mounted) {
                    final content = buildDateMenuExport(
                      picked,
                      context.read<MenuProvider>(),
                      context.read<RecipeProvider>(),
                    );
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => ExportPreviewScreen(title: '菜单导出', content: content),
                    ));
                  }
                },
                icon: const Icon(Icons.calendar_month),
                label: const Text('导出某天菜单'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmResetData(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重置数据'),
        content: const Text('这将清除所有自定义菜谱和菜单，恢复为默认数据。\n\n确定要继续吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await DatabaseService().clearAllData();
                if (mounted) {
                  await Future.wait([
                    context.read<RecipeProvider>().refresh(),
                    context.read<AppProvider>().refresh(),
                    context.read<MenuProvider>().refresh(),
                  ]);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('数据已重置为默认')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('重置失败: $e')),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppConstants.errorColor),
            child: const Text('确定重置'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('家的味道'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('家庭菜谱管理应用'),
            const SizedBox(height: 8),
            Text('版本: ${AppConstants.appVersion}'),
            const SizedBox(height: 8),
            Text(
              '一款专注家庭菜谱管理与菜单规划的应用，'
              '支持分类浏览、日期安排、数据导出等功能。',
              style: TextStyle(fontSize: 13, color: AppConstants.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}
