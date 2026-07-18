import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/member.dart';
import '../../utils/constants.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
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
        title: const Text('家庭'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<AppProvider>(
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

          final members = provider.members;

          return RefreshIndicator(
            onRefresh: () => provider.refresh(),
            child: ListView(
              padding: const EdgeInsets.all(AppConstants.paddingMedium),
              children: [
                // 家庭名称卡片
                _buildFamilyHeader(provider),
                const SizedBox(height: AppConstants.paddingLarge),

                // 成员标题栏
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '家庭成员 (${provider.memberCount})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    if (provider.isOwner)
                      TextButton.icon(
                        onPressed: () => _showInviteDialog(context),
                        icon: const Icon(Icons.person_add, size: 18),
                        label: const Text('邀请'),
                      ),
                  ],
                ),

                // 成员列表
                ...members.map((member) => _buildMemberCard(context, member, provider)),

                if (members.isEmpty) ...[
                  const SizedBox(height: 32),
                  Center(
                    child: Text(
                      '还没有家庭成员',
                      style: TextStyle(color: AppConstants.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFamilyHeader(AppProvider provider) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      ),
      color: AppConstants.primaryColor,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.home, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider.familyName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${provider.memberCount} 位成员',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.people,
              color: Colors.white.withOpacity(0.3),
              size: 40,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberCard(BuildContext context, Member member, AppProvider provider) {
    final isOwner = member.isOwner;
    final canRemove = provider.isOwner && !isOwner;

    // 用 name 第一个字作为头像
    final avatarChar = member.name.isNotEmpty ? member.name[0] : '?';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: AppConstants.cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        side: BorderSide(color: AppConstants.outlineColor.withOpacity(0.5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: _parseColor(member.color),
          child: Text(
            avatarChar,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Text(
              member.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (isOwner) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppConstants.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  member.role,
                  style: TextStyle(
                    color: AppConstants.primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          isOwner ? '群主' : member.role,
          style: TextStyle(
            color: AppConstants.textSecondary,
            fontSize: 13,
          ),
        ),
        trailing: canRemove
            ? IconButton(
                icon: Icon(Icons.remove_circle_outline, color: AppConstants.errorColor),
                onPressed: () => _confirmRemoveMember(context, member, provider),
                tooltip: '移除成员',
              )
            : null,
      ),
    );
  }

  void _confirmRemoveMember(BuildContext context, Member member, AppProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移除成员'),
        content: Text('确定要移除 ${member.name} 吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.removeMember(member.id);
            },
            style: TextButton.styleFrom(foregroundColor: AppConstants.errorColor),
            child: const Text('移除'),
          ),
        ],
      ),
    );
  }

  void _showInviteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('邀请家人'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('将以下邀请码分享给家人：'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              decoration: BoxDecoration(
                color: AppConstants.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                AppConstants.inviteCode,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: AppConstants.primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '（演示功能）',
              style: TextStyle(
                fontSize: 12,
                color: AppConstants.textSecondary,
              ),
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

  Color _parseColor(String colorString) {
    try {
      return Color(int.parse(colorString.replaceFirst('#', '0xFF')));
    } catch (e) {
      return AppConstants.primaryColor;
    }
  }
}
