import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../models/recipe.dart';
import '../../models/category.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/app_provider.dart';
import '../../utils/constants.dart';

/// 菜谱编辑页面
class EditorScreen extends StatefulWidget {
  final String? recipeId;

  const EditorScreen({super.key, this.recipeId});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _notesController = TextEditingController();

  List<RecipeCategory> _categories = [];
  String? _selectedRecipeCategoryId;
  String? _coverPath;
  String _emoji = '🍳';
  String _color = '#cccccc';
  List<IngredientItem> _ingredients = [];
  List<IngredientItem> _seasonings = [];
  List<String> _steps = [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  // 表单输入文字样式
  static const _inputStyle = TextStyle(color: Colors.black87, fontSize: 16);
  // 输入框装饰
  static final _inputDecoration = (String label, String hint) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey[300]!),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey[300]!),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF43785B), width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
  final List<String> _availableEmojis = [
    '🍳', '🍲', '🍜', '🍝', '🍱', '🍘', '🍙', '🍚', '🍛', '🍢',
    '🍣', '🍤', '🍥', '🍡', '🥟', '🥠', '🥡', '🥘', '🍲', '🍛',
    '🍗', '🍖', '🍕', '🌭', '🍔', '🍟', '🥙', '🥪', '🌮', '🌯',
    '🥗', '🥬', '🥒', '🌽', '🥕', '🥔', '🍠', '🍆', '🍅', '🥝',
  ];

  // 可用的颜色列表
  final List<String> _availableColors = [
    '#f8d4c5', '#e9c5ad', '#d5e7ca', '#f4e3ad',
    '#dfcfb8', '#dce7c4', '#e8d4b8', '#d4e7ca',
    '#c9deb0', '#b8d4e7', '#d4b8e7', '#e7d4b8',
  ];

  @override
  void initState() {
    super.initState();
    _checkPermission();
    _initializeData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// 检查权限
  void _checkPermission() {
    final appProvider = context.read<AppProvider>();
    if (!appProvider.isOwner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无管理权限')),
        );
      });
    }
  }

  /// 初始化数据
  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final recipeProvider = context.read<RecipeProvider>();
      _categories = recipeProvider.categories;

      // 如果是编辑模式，加载现有数据
      if (widget.recipeId != null) {
        final recipe = recipeProvider.getRecipeById(widget.recipeId!);
        if (recipe != null) {
          _nameController.text = recipe.name;
          _descController.text = recipe.desc;
          _notesController.text = recipe.notes;
          _selectedRecipeCategoryId = recipe.categoryId;
          _coverPath = recipe.coverPath;
          _emoji = recipe.emoji;
          _color = recipe.color;
          _ingredients = recipe.ingredients;
          _seasonings = recipe.seasonings;
          _steps = recipe.steps;
        } else {
          // 设置默认分类
          _selectedRecipeCategoryId = _categories.isNotEmpty ? _categories.first.id : null;
        }
      } else {
        // 新建模式，设置默认值
        _selectedRecipeCategoryId = _categories.isNotEmpty ? _categories.first.id : null;
        _ingredients = [IngredientItem(name: '', amount: '')];
        _seasonings = [IngredientItem(name: '', amount: '')];
        _steps = [''];
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载数据失败: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppConstants.paddingMedium),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 基本信息
              _buildBasicInfo(context),

              SizedBox(height: AppConstants.paddingLarge),

              // 分类和封面
              _buildRecipeCategoryAndCover(context),

              SizedBox(height: AppConstants.paddingLarge),

              // Emoji和颜色
              _buildEmojiAndColor(context),

              SizedBox(height: AppConstants.paddingLarge),

              // 食材
              _buildIngredientsSection(context),

              SizedBox(height: AppConstants.paddingLarge),

              // 调料
              _buildSeasoningsSection(context),

              SizedBox(height: AppConstants.paddingLarge),

              // 步骤
              _buildStepsSection(context),

              SizedBox(height: AppConstants.paddingLarge),

              // 备注
              Text(
                '备注',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              SizedBox(height: AppConstants.paddingMedium),
              TextFormField(
                controller: _notesController,
                style: _inputStyle,
                decoration: _inputDecoration('烹饪技巧 / 注意事项', '可记录该菜的技巧、窍门或注意点'),
                maxLines: 4,
              ),

              SizedBox(height: AppConstants.paddingLarge),

              // 编辑模式下显示删除按钮
              if (widget.recipeId != null) ...[
                const Divider(),
                SizedBox(height: AppConstants.paddingMedium),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isDeleting ? null : () => _confirmDelete(context),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('删除菜谱'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppConstants.errorColor,
                      side: BorderSide(color: AppConstants.errorColor),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],

              SizedBox(height: AppConstants.paddingXLarge),
            ],
          ),
        ),
      ),
    );
  }

  /// 确认删除对话框
  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除菜谱'),
        content: Text('确定要删除「${_nameController.text}」吗？\n删除后无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteRecipe(context);
            },
            style: TextButton.styleFrom(foregroundColor: AppConstants.errorColor),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  /// 执行删除
  Future<void> _deleteRecipe(BuildContext context) async {
    if (widget.recipeId == null) return;

    setState(() => _isDeleting = true);

    try {
      final recipeProvider = context.read<RecipeProvider>();
      await recipeProvider.deleteRecipe(widget.recipeId!);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('菜谱已删除'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败: $e')),
        );
      }
    }
  }

  /// 构建应用栏
  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      title: Text(widget.recipeId != null ? '编辑菜谱' : '新建菜谱'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        // 编辑模式下显示删除按钮
        if (widget.recipeId != null && !_isSaving && !_isDeleting)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
            tooltip: '删除菜谱',
          ),
        if (!_isSaving && !_isDeleting)
          TextButton(
            onPressed: () => _saveRecipe(context),
            child: const Text('保存'),
          )
        else
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      ],
    );
  }

  /// 构建基本信息
  Widget _buildBasicInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '基本信息',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: AppConstants.paddingMedium),

        // 名称
        TextFormField(
          controller: _nameController,
          style: _inputStyle,
          decoration: _inputDecoration('菜谱名称', '请输入菜谱名称'),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return '请输入菜谱名称';
            }
            return null;
          },
        ),

        SizedBox(height: AppConstants.paddingMedium),

        // 描述
        TextFormField(
          controller: _descController,
          style: _inputStyle,
          decoration: _inputDecoration('描述', '请输入菜谱描述'),
          maxLines: 3,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return '请输入菜谱描述';
            }
            return null;
          },
        ),
      ],
    );
  }

  /// 构建分类和封面
  Widget _buildRecipeCategoryAndCover(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '分类和封面',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: AppConstants.paddingMedium),

        // 分类选择
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedRecipeCategoryId,
                style: _inputStyle,
                decoration: _inputDecoration('分类', '请选择分类'),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name, style: _inputStyle),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedRecipeCategoryId = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请选择分类';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () => _showAddCategoryDialog(context),
              icon: const Icon(Icons.add_circle_outline),
              color: AppConstants.primaryColor,
              tooltip: '新增分类',
              style: IconButton.styleFrom(
                backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
              ),
            ),
          ],
        ),

        SizedBox(height: AppConstants.paddingMedium),

        // 封面上传
        _buildCoverUploader(context),
      ],
    );
  }

  /// 构建封面上传器
  Widget _buildCoverUploader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '封面图片',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        SizedBox(height: AppConstants.paddingSmall),
        GestureDetector(
          onTap: () => _pickImage(context),
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: AppConstants.surfaceVariant,
              borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              border: Border.all(color: AppConstants.outlineColor),
            ),
            child: _coverPath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
                    child: Image.file(
                      File(_coverPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildUploadPlaceholder();
                      },
                    ),
                  )
                : _buildUploadPlaceholder(),
          ),
        ),
      ],
    );
  }

  /// 构建上传占位符
  Widget _buildUploadPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate,
            size: AppConstants.iconSizeLarge,
            color: AppConstants.textSecondary,
          ),
          SizedBox(height: AppConstants.paddingXSmall),
          Text(
            '点击上传封面',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppConstants.textSecondary,
                ),
          ),
        ],
      ),
    );
  }

  /// 构建Emoji和颜色选择
  Widget _buildEmojiAndColor(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '图标和颜色',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: AppConstants.paddingMedium),

        // Emoji选择
        Text(
          '选择图标',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        SizedBox(height: AppConstants.paddingSmall),
        Container(
          height: 60,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _availableEmojis.length,
            itemBuilder: (context, index) {
              final emoji = _availableEmojis[index];
              final isSelected = emoji == _emoji;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _emoji = emoji;
                  });
                },
                child: Container(
                  width: 50,
                  margin: EdgeInsets.only(right: AppConstants.paddingXSmall),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppConstants.primaryContainer
                        : AppConstants.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
                    border: Border.all(
                      color: isSelected ? AppConstants.primaryColor : AppConstants.outlineColor,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      emoji,
                      style: TextStyle(fontSize: 24),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        SizedBox(height: AppConstants.paddingMedium),

        // 颜色选择
        Text(
          '选择颜色',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        SizedBox(height: AppConstants.paddingSmall),
        Container(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _availableColors.length,
            itemBuilder: (context, index) {
              final color = _availableColors[index];
              final isSelected = color == _color;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _color = color;
                  });
                },
                child: Container(
                  width: 40,
                  margin: EdgeInsets.only(right: AppConstants.paddingXSmall),
                  decoration: BoxDecoration(
                    color: _parseColor(color),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
                    border: Border.all(
                      color: isSelected ? AppConstants.primaryColor : AppConstants.outlineColor,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// 构建食材部分
  Widget _buildIngredientsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '食材',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            TextButton.icon(
              onPressed: () => _addIngredient(),
              icon: const Icon(Icons.add),
              label: const Text('添加食材'),
            ),
          ],
        ),
        SizedBox(height: AppConstants.paddingMedium),
        ...List.generate(_ingredients.length, (index) {
          return _buildIngredientItem(index, true);
        }),
      ],
    );
  }

  /// 构建食材项
  Widget _buildIngredientItem(int index, bool isIngredient) {
    final items = isIngredient ? _ingredients : _seasonings;
    final item = items[index];

    return Padding(
      padding: EdgeInsets.only(bottom: AppConstants.paddingSmall),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              initialValue: item.name,
              style: _inputStyle,
              decoration: _inputDecoration(
                isIngredient ? '食材名称' : '调料名称',
                '请输入',
              ),
              onChanged: (value) {
                setState(() {
                  items[index] = IngredientItem(name: value, amount: item.amount);
                });
              },
            ),
          ),
          SizedBox(width: AppConstants.paddingSmall),
          Expanded(
            child: TextFormField(
              initialValue: item.amount,
              style: _inputStyle,
              decoration: _inputDecoration('用量', '例如：2个'),
              onChanged: (value) {
                setState(() {
                  items[index] = IngredientItem(name: item.name, amount: value);
                });
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle, color: Colors.red),
            onPressed: () => _removeItem(index, isIngredient),
          ),
        ],
      ),
    );
  }

  /// 构建调料部分
  Widget _buildSeasoningsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '调料',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            TextButton.icon(
              onPressed: () => _addSeasoning(),
              icon: const Icon(Icons.add),
              label: const Text('添加调料'),
            ),
          ],
        ),
        SizedBox(height: AppConstants.paddingMedium),
        ...List.generate(_seasonings.length, (index) {
          return _buildIngredientItem(index, false);
        }),
      ],
    );
  }

  /// 构建步骤部分
  Widget _buildStepsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '步骤',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            TextButton.icon(
              onPressed: () => _addStep(),
              icon: const Icon(Icons.add),
              label: const Text('添加步骤'),
            ),
          ],
        ),
        SizedBox(height: AppConstants.paddingMedium),
        ...List.generate(_steps.length, (index) {
          return _buildStepItem(index);
        }),
      ],
    );
  }

  /// 构建步骤项
  Widget _buildStepItem(int index) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppConstants.paddingSmall),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 步骤编号
          Container(
            width: 24,
            height: 24,
            margin: EdgeInsets.only(top: AppConstants.paddingSmall),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppConstants.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ),
          SizedBox(width: AppConstants.paddingSmall),

          // 步骤内容
          Expanded(
            child: TextFormField(
              initialValue: _steps[index],
              style: _inputStyle,
              decoration: _inputDecoration('步骤 ${index + 1}', '请描述这一步'),
              maxLines: 3,
              onChanged: (value) {
                setState(() {
                  _steps[index] = value;
                });
              },
            ),
          ),

          // 删除按钮
          IconButton(
            icon: const Icon(Icons.remove_circle, color: Colors.red),
            onPressed: () => _removeStep(index),
          ),
        ],
      ),
    );
  }

  /// 添加食材
  void _addIngredient() {
    setState(() {
      _ingredients.add(IngredientItem(name: '', amount: ''));
    });
  }

  /// 添加调料
  void _addSeasoning() {
    setState(() {
      _seasonings.add(IngredientItem(name: '', amount: ''));
    });
  }

  /// 添加步骤
  void _addStep() {
    setState(() {
      _steps.add('');
    });
  }

  /// 移除食材/调料
  void _removeItem(int index, bool isIngredient) {
    setState(() {
      if (isIngredient && _ingredients.length > 1) {
        _ingredients.removeAt(index);
      } else if (!isIngredient && _seasonings.length > 1) {
        _seasonings.removeAt(index);
      }
    });
  }

  /// 移除步骤
  void _removeStep(int index) {
    setState(() {
      if (_steps.length > 1) {
        _steps.removeAt(index);
      }
    });
  }

  /// 显示新增分类对话框
  void _showAddCategoryDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增分类'),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: _inputStyle,
          decoration: _inputDecoration('分类名称', '例如：凉菜、烘焙'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final provider = context.read<RecipeProvider>();
                await provider.addRecipeCategory(name);
                if (mounted) {
                  // 刷新分类列表并选中新分类
                  setState(() {
                    _categories = provider.categories;
                    final newCat = _categories.lastWhere(
                      (c) => c.name == name,
                      orElse: () => _categories.last,
                    );
                    _selectedRecipeCategoryId = newCat.id;
                  });
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('添加分类失败: $e')),
                  );
                }
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  /// 选择图片
  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 600,
    );

    if (pickedFile != null) {
      setState(() {
        _coverPath = pickedFile.path;
      });
    }
  }

  /// 解析颜色
  Color _parseColor(String colorString) {
    try {
      return Color(int.parse(colorString.replaceFirst('#', '0xFF')));
    } catch (e) {
      return AppConstants.categoryColors.values.first;
    }
  }

  /// 保存菜谱
  Future<void> _saveRecipe(BuildContext context) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // 验证食材、调料和步骤
    final validIngredients = _ingredients.where((item) => item.name.trim().isNotEmpty).toList();
    final validSeasonings = _seasonings.where((item) => item.name.trim().isNotEmpty).toList();
    final validSteps = _steps.where((step) => step.trim().isNotEmpty).toList();

    if (validIngredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少添加一个食材')),
      );
      return;
    }

    if (validSteps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少添加一个步骤')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final recipeProvider = context.read<RecipeProvider>();
      final recipe = Recipe(
        id: widget.recipeId ?? 'r${DateTime.now().millisecondsSinceEpoch}',
        categoryId: _selectedRecipeCategoryId!,
        name: _nameController.text.trim(),
        desc: _descController.text.trim(),
        emoji: _emoji,
        color: _color,
        coverPath: _coverPath,
        ingredients: validIngredients,
        seasonings: validSeasonings,
        steps: validSteps,
        notes: _notesController.text.trim(),
        favorite: false,
      );

      if (widget.recipeId != null) {
        // 编辑模式
        await recipeProvider.updateRecipe(recipe);
      } else {
        // 新建模式
        await recipeProvider.addRecipe(recipe);
      }

      if (mounted) {
        // 返回并刷新数据
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.recipeId != null ? '菜谱已更新' : '菜谱已创建'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }
}