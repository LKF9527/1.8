import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/recipe.dart';
import '../models/category.dart';
import '../models/menu.dart';
import '../models/member.dart';
import '../models/user.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // 数据库当前版本号。升级时递增此值并在 onUpgrade 中写迁移逻辑。
  static const int _dbVersion = 3;

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'family_recipe.db');

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// 首次创建数据库时调用
  Future<void> _onCreate(Database db, int version) async {
    // 创建分类表
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    // 创建菜谱表
    await db.execute('''
      CREATE TABLE recipes (
        id TEXT PRIMARY KEY,
        categoryId TEXT NOT NULL,
        name TEXT NOT NULL,
        desc TEXT,
        emoji TEXT,
        color TEXT,
        coverPath TEXT,
        ingredients TEXT NOT NULL,
        seasonings TEXT NOT NULL,
        steps TEXT NOT NULL,
        notes TEXT DEFAULT '',
        favorite INTEGER DEFAULT 0,
        FOREIGN KEY (categoryId) REFERENCES categories (id)
      )
    ''');

    // 创建菜单表
    await db.execute('''
      CREATE TABLE menus (
        date TEXT PRIMARY KEY,
        recipeIds TEXT NOT NULL
      )
    ''');

    // 创建成员表
    await db.execute('''
      CREATE TABLE members (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        avatar TEXT NOT NULL,
        color TEXT NOT NULL
      )
    ''');

    // 创建用户表
    await db.execute('''
      CREATE TABLE user (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        avatar TEXT NOT NULL,
        family TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');

    // 创建设置表
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // 初始化默认数据
    await _initDefaultData(db);
  }

  /// 数据库升级时调用（oldVersion < newVersion）
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE recipes ADD COLUMN notes TEXT DEFAULT ''");
    }
    if (oldVersion < 3) {
      // 新增「炖菜」分类
      await db.insert('categories', RecipeCategory(id: 'c5', name: '炖菜').toJson(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _initDefaultData(Database db) async {
    // 默认分类
    final defaultCategories = [
      RecipeCategory(id: 'c1', name: '家常菜'),
      RecipeCategory(id: 'c2', name: '汤羹'),
      RecipeCategory(id: 'c3', name: '主食'),
      RecipeCategory(id: 'c4', name: '轻食'),
      RecipeCategory(id: 'c5', name: '炖菜'),
    ];

    for (var category in defaultCategories) {
      await db.insert('categories', category.toJson());
    }

    // 默认用户
    final defaultUser = User(
      name: '林小满',
      avatar: '林',
      family: '小满一家',
      role: 'owner',
    );
    await db.insert('user', defaultUser.toJson());

    // 默认成员
    final defaultMembers = [
      Member(id: 'm1', name: '林小满', role: '创建者', avatar: '林', color: '#e79c75'),
      Member(id: 'm2', name: '陈先生', role: '家庭成员', avatar: '陈', color: '#7b9f87'),
      Member(id: 'm3', name: '奶奶', role: '家庭成员', avatar: '奶', color: '#c69c74'),
    ];

    for (var member in defaultMembers) {
      await db.insert('members', member.toJson());
    }

    // 默认菜谱
    final defaultRecipes = [
      Recipe(
        id: 'r1',
        categoryId: 'c1',
        name: '番茄炒蛋',
        desc: '酸甜开胃，全家都爱',
        emoji: '🍅',
        color: '#f8d4c5',
        ingredients: [
          IngredientItem(name: '番茄', amount: '2个'),
          IngredientItem(name: '鸡蛋', amount: '3枚'),
          IngredientItem(name: '香葱', amount: '1根'),
        ],
        seasonings: [
          IngredientItem(name: '盐', amount: '2克'),
          IngredientItem(name: '白糖', amount: '5克'),
          IngredientItem(name: '食用油', amount: '15毫升'),
        ],
        steps: [
          '番茄洗净切成小块，鸡蛋加入少许盐打散。',
          '热锅倒油，将蛋液炒至蓬松后盛出。',
          '留底油炒软番茄，加入白糖和盐。',
          '倒回鸡蛋翻炒均匀，撒上葱花即可。'
        ],
        favorite: true,
      ),
      Recipe(
        id: 'r2',
        categoryId: 'c1',
        name: '可乐鸡翅',
        desc: '色泽红亮，鲜香入味',
        emoji: '🍗',
        color: '#e9c5ad',
        ingredients: [
          IngredientItem(name: '鸡翅中', amount: '10个'),
          IngredientItem(name: '姜', amount: '3片'),
        ],
        seasonings: [
          IngredientItem(name: '可乐', amount: '330毫升'),
          IngredientItem(name: '生抽', amount: '20毫升'),
          IngredientItem(name: '老抽', amount: '5毫升'),
        ],
        steps: [
          '鸡翅洗净后两面划刀，冷水下锅焯水。',
          '锅内少油，将鸡翅煎至两面金黄。',
          '加入姜片、生抽、老抽和可乐。',
          '中火焖煮20分钟，大火收汁。'
        ],
        favorite: false,
      ),
      Recipe(
        id: 'r3',
        categoryId: 'c1',
        name: '清炒西兰花',
        desc: '清爽脆嫩，简单健康',
        emoji: '🥦',
        color: '#d5e7ca',
        ingredients: [
          IngredientItem(name: '西兰花', amount: '1颗'),
          IngredientItem(name: '蒜', amount: '3瓣'),
        ],
        seasonings: [
          IngredientItem(name: '盐', amount: '2克'),
          IngredientItem(name: '食用油', amount: '10毫升'),
        ],
        steps: [
          '西兰花切小朵，用盐水浸泡后洗净。',
          '沸水中滴油，将西兰花焯水1分钟。',
          '热锅爆香蒜末，倒入西兰花。',
          '大火翻炒，加盐调味后出锅。'
        ],
        favorite: true,
      ),
      Recipe(
        id: 'r4',
        categoryId: 'c2',
        name: '玉米排骨汤',
        desc: '清甜滋润，暖心暖胃',
        emoji: '🌽',
        color: '#f4e3ad',
        ingredients: [
          IngredientItem(name: '排骨', amount: '500克'),
          IngredientItem(name: '甜玉米', amount: '1根'),
          IngredientItem(name: '胡萝卜', amount: '1根'),
        ],
        seasonings: [
          IngredientItem(name: '盐', amount: '3克'),
          IngredientItem(name: '姜', amount: '3片'),
        ],
        steps: [
          '排骨冷水下锅焯去血沫，洗净。',
          '玉米切段，胡萝卜切滚刀块。',
          '所有食材放入锅中，加足量清水。',
          '炖煮60分钟，出锅前加盐。'
        ],
        favorite: false,
      ),
      Recipe(
        id: 'r5',
        categoryId: 'c3',
        name: '香菇鸡肉焖饭',
        desc: '一锅搞定，饭菜喷香',
        emoji: '🍚',
        color: '#dfcfb8',
        ingredients: [
          IngredientItem(name: '大米', amount: '2杯'),
          IngredientItem(name: '鸡腿肉', amount: '250克'),
          IngredientItem(name: '香菇', amount: '6朵'),
        ],
        seasonings: [
          IngredientItem(name: '生抽', amount: '15毫升'),
          IngredientItem(name: '蚝油', amount: '10克'),
        ],
        steps: [
          '鸡腿肉切块，香菇切片。',
          '鸡肉炒至变色，加入香菇和调料。',
          '大米洗净，铺上炒好的食材。',
          '按正常煮饭水量焖熟，拌匀。'
        ],
        favorite: false,
      ),
      Recipe(
        id: 'r6',
        categoryId: 'c4',
        name: '鲜虾牛油果沙拉',
        desc: '低负担的缤纷一餐',
        emoji: '🥗',
        color: '#dce7c4',
        ingredients: [
          IngredientItem(name: '鲜虾', amount: '8只'),
          IngredientItem(name: '牛油果', amount: '1个'),
          IngredientItem(name: '生菜', amount: '150克'),
        ],
        seasonings: [
          IngredientItem(name: '橄榄油', amount: '10毫升'),
          IngredientItem(name: '黑胡椒', amount: '1克'),
        ],
        steps: [
          '鲜虾去壳去线煮熟。',
          '蔬菜洗净沥干，牛油果切块。',
          '所有食材装盘。',
          '淋橄榄油，研磨黑胡椒拌匀。'
        ],
        favorite: false,
      ),
      Recipe(
        id: 'r7',
        categoryId: 'c1',
        name: '大葱炒鸡蛋',
        desc: '家常快手素菜，鲜香下饭',
        emoji: '🥚',
        color: '#f8e8c5',
        ingredients: [
          IngredientItem(name: '大葱', amount: '2根'),
          IngredientItem(name: '鸡蛋', amount: '3枚'),
        ],
        seasonings: [
          IngredientItem(name: '黄豆酱', amount: '1勺'),
          IngredientItem(name: '蚝油', amount: '1勺'),
          IngredientItem(name: '生抽', amount: '1勺'),
        ],
        steps: [
          '鸡蛋加盐打散，大葱切段，混合料汁。',
          '热油炒熟鸡蛋盛出。',
          '下葱段炒至变软出香。',
          '倒回鸡蛋混合炒匀，加入调好的料汁出锅。',
        ],
      ),
      Recipe(
        id: 'r8',
        categoryId: 'c1',
        name: '西红柿炒鸡蛋',
        desc: '经典家常小炒，酸甜适口',
        emoji: '🍅',
        color: '#f8d4c5',
        ingredients: [
          IngredientItem(name: '西红柿', amount: '2个'),
          IngredientItem(name: '鸡蛋', amount: '3枚'),
        ],
        seasonings: [],
        steps: [
          '鸡蛋打散，西红柿切块。',
          '蛋液下锅炒熟盛出。',
          '放入西红柿炒出汤汁。',
          '倒鸡蛋翻匀即可。',
        ],
      ),
      Recipe(
        id: 'r9',
        categoryId: 'c1',
        name: '酸辣土豆丝',
        desc: '清爽开胃家常小炒',
        emoji: '🥔',
        color: '#f0e0c0',
        ingredients: [
          IngredientItem(name: '土豆', amount: '2个'),
          IngredientItem(name: '干辣椒', amount: '3个'),
          IngredientItem(name: '青椒', amount: '1个'),
        ],
        seasonings: [],
        steps: [
          '土豆切丝泡水沥干。',
          '干辣椒爆香下土豆丝。',
          '大火快速翻炒断生，加入米醋、少许生抽。',
          '翻炒均匀，最后加入青椒和香菜直接出锅。',
        ],
      ),
      Recipe(
        id: 'r10',
        categoryId: 'c1',
        name: '葱烧豆腐',
        desc: '软嫩入味素菜',
        emoji: '🧈',
        color: '#f5e6c8',
        ingredients: [
          IngredientItem(name: '嫩豆腐', amount: '1块'),
          IngredientItem(name: '大葱', amount: '2根'),
        ],
        seasonings: [],
        steps: [
          '豆腐切块，大葱切段，蚝油、黄豆酱、生抽、白糖、淀粉、水混合成料汁。',
          '煎豆腐至两面微黄盛出。',
          '葱段炒香放入豆腐，炒香加入料汁。',
          '小火焖片刻炒匀出锅。',
        ],
      ),
      Recipe(
        id: 'r11',
        categoryId: 'c1',
        name: '红烧茄子',
        desc: '软糯鲜香下饭菜品',
        emoji: '🍆',
        color: '#d4b8e0',
        ingredients: [
          IngredientItem(name: '茄子', amount: '2根'),
        ],
        seasonings: [
          IngredientItem(name: '豆瓣酱', amount: '1勺'),
        ],
        steps: [
          '茄子切条控水。',
          '茄子煎软盛出备用。',
          '炒出豆瓣酱红油下茄子。',
          '翻炒入味出锅。',
        ],
      ),
      Recipe(
        id: 'r12',
        categoryId: 'c1',
        name: '辣椒炒肉',
        desc: '经典下饭荤素小炒',
        emoji: '🌶️',
        color: '#f0d0c0',
        ingredients: [
          IngredientItem(name: '螺丝椒', amount: '4个'),
          IngredientItem(name: '五花肉', amount: '200克'),
        ],
        seasonings: [
          IngredientItem(name: '黄豆酱', amount: '1勺'),
        ],
        steps: [
          '猪肉切片，螺丝椒切块。',
          '油烧热加入五花肉，炒至微焦。',
          '加入老抽上色，生抽黄豆酱白糖调味。',
          '大火，螺丝椒下锅翻炒断生。',
        ],
      ),
      Recipe(
        id: 'r13',
        categoryId: 'c1',
        name: '手撕包菜',
        desc: '脆爽开胃快手菜',
        emoji: '🥬',
        color: '#d5e8c5',
        ingredients: [
          IngredientItem(name: '包菜', amount: '半个'),
          IngredientItem(name: '干辣椒', amount: '3个'),
        ],
        seasonings: [],
        steps: [
          '包菜手撕大片洗净。',
          '干辣椒、花椒加五花肉爆香。',
          '加入包菜大火快速翻炒，加入生抽、盐、锅边醋。',
        ],
      ),
      Recipe(
        id: 'r14',
        categoryId: 'c1',
        name: '干煸豆角',
        desc: '干香酥脆素菜',
        emoji: '🫘',
        color: '#c8d8b0',
        ingredients: [
          IngredientItem(name: '豆角', amount: '300克'),
          IngredientItem(name: '干辣椒', amount: '3个'),
        ],
        seasonings: [],
        steps: [
          '豆角洗净沥干水分。',
          '小火煎至表皮起皱盛出。',
          '炒香干辣椒、花椒，加入豆角。',
          '大火翻炒，加入适量生抽、白糖、盐。',
        ],
      ),
      Recipe(
        id: 'r15',
        categoryId: 'c5',
        name: '白菜炖粉条',
        desc: '暖心家常炖菜',
        emoji: '🥘',
        color: '#e8d0b0',
        ingredients: [
          IngredientItem(name: '白菜', amount: '半颗'),
          IngredientItem(name: '粉条', amount: '1把'),
          IngredientItem(name: '五花肉', amount: '150克'),
        ],
        seasonings: [
          IngredientItem(name: '黄豆酱', amount: '1勺'),
        ],
        steps: [
          '白菜切片，粉条泡软。',
          '炒焦五花肉，加入黄豆酱、生抽、老抽炒香，下入白菜。',
          '加水放入粉条炖煮。',
          '炖软拌匀出锅。',
        ],
      ),
      Recipe(
        id: 'r16',
        categoryId: 'c1',
        name: '油焖大虾',
        desc: '鲜甜味美海鲜菜',
        emoji: '🦐',
        color: '#f0c0a0',
        ingredients: [
          IngredientItem(name: '大虾', amount: '500克'),
          IngredientItem(name: '大葱', amount: '1根'),
          IngredientItem(name: '生姜', amount: '1块'),
        ],
        seasonings: [],
        steps: [
          '大虾剪须开背去虾线，葱姜切细丝。',
          '下锅煎至变红，敲打虾头出虾油。',
          '加入葱姜丝、两个辣椒、花椒，翻炒一会。',
          '加入生抽、醋、多一点白糖、少量水小火焖煮入味（10min），汤汁收浓出锅，加入香菜。',
        ],
      ),
      Recipe(
        id: 'r17',
        categoryId: 'c1',
        name: '蚝油娃娃菜',
        desc: '清甜鲜美的素菜',
        emoji: '🥬',
        color: '#d8e8c0',
        ingredients: [
          IngredientItem(name: '娃娃菜', amount: '2颗'),
        ],
        seasonings: [
          IngredientItem(name: '蚝油', amount: '1勺'),
        ],
        steps: [
          '娃娃菜洗净切对半，蒜切末。',
          '水开下锅焯水至变软捞出过凉水。',
          '起锅烧油，加入蒜末，炒黄加入生抽、蚝油、糖。',
          '浇在娃娃菜上。',
        ],
      ),
      Recipe(
        id: 'r18',
        categoryId: 'c1',
        name: '糖醋排骨',
        desc: '酸甜软糯经典硬菜',
        emoji: '🍖',
        color: '#e0b8a0',
        ingredients: [
          IngredientItem(name: '排骨', amount: '500克'),
        ],
        seasonings: [
          IngredientItem(name: '大料', amount: '2个'),
        ],
        steps: [
          '排骨焯水捞出沥干。',
          '炒糖色，加入排骨翻炒，加入葱姜、大料炒香。',
          '加入生抽、醋、白糖、蚝油，加开水炖煮（20min）。',
          '盖盖煮熟，大火收浓汤汁出锅。',
        ],
      ),
      Recipe(
        id: 'r19',
        categoryId: 'c1',
        name: '临沂炒鸡',
        desc: '鲁式特色硬菜，酱香浓郁肉紧实',
        emoji: '🐔',
        color: '#e8c8a0',
        ingredients: [
          IngredientItem(name: '公鸡块', amount: '1只'),
          IngredientItem(name: '青红椒', amount: '各1个'),
          IngredientItem(name: '葱姜蒜', amount: '适量'),
        ],
        seasonings: [
          IngredientItem(name: '甜面酱', amount: '1勺'),
          IngredientItem(name: '黄豆酱', amount: '1勺'),
          IngredientItem(name: '白芷', amount: '2片'),
          IngredientItem(name: '大料', amount: '2个'),
        ],
        steps: [
          '鸡块洗净沥干，青红椒切块备用。',
          '将姜片炒干，加入白芷稍微炒香，下鸡块炒至焦黄（使劲炒）。',
          '加入大葱继续炒香，放入两种酱料炒出酱香味，加入生抽、蚝油、老抽调色。',
          '加开水盖盖焖炖（蛋鸡20min），大火收汁，放辣椒、大蒜翻匀出锅。',
        ],
      ),
      Recipe(
        id: 'r20',
        categoryId: 'c1',
        name: '麻辣小龙虾',
        desc: '麻辣鲜香夜宵硬菜',
        emoji: '🦞',
        color: '#e04030',
        ingredients: [
          IngredientItem(name: '小龙虾', amount: '2斤'),
          IngredientItem(name: '干辣椒', amount: '10个'),
          IngredientItem(name: '葱姜蒜', amount: '适量'),
        ],
        seasonings: [
          IngredientItem(name: '豆瓣酱', amount: '2勺'),
          IngredientItem(name: '火锅底料', amount: '1块'),
          IngredientItem(name: '大料', amount: '适量'),
        ],
        steps: [
          '小龙虾刷洗去头留黄，一定不要去虾线。',
          '下龙虾过油炸至断生。',
          '葱姜蒜、干辣椒、花椒麻椒、大料爆香，炒出豆瓣酱、火锅底料红油。',
          '倒入小龙虾大火翻炒，加入生抽、老抽、蚝油，加入两瓶啤酒+水。',
          '不盖盖煮20min，焖煮入味收汁出锅。',
        ],
      ),
    ];

    for (var recipe in defaultRecipes) {
      await db.insert('recipes', recipe.toJson());
    }
  }

  // 菜谱操作
  Future<List<Recipe>> getRecipes() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('recipes');
    return List.generate(maps.length, (i) => Recipe.fromJson(maps[i]));
  }

  Future<Recipe?> getRecipeById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'recipes',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Recipe.fromJson(maps.first);
  }

  Future<List<Recipe>> getRecipesByRecipeCategory(String categoryId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'recipes',
      where: 'categoryId = ?',
      whereArgs: [categoryId],
    );
    return List.generate(maps.length, (i) => Recipe.fromJson(maps[i]));
  }

  Future<List<Recipe>> getFavoriteRecipes() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'recipes',
      where: 'favorite = ?',
      whereArgs: [1],
    );
    return List.generate(maps.length, (i) => Recipe.fromJson(maps[i]));
  }

  Future<void> insertRecipe(Recipe recipe) async {
    final db = await database;
    await db.insert('recipes', recipe.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateRecipe(Recipe recipe) async {
    final db = await database;
    await db.update(
      'recipes',
      recipe.toJson(),
      where: 'id = ?',
      whereArgs: [recipe.id],
    );
  }

  Future<void> deleteRecipe(String id) async {
    final db = await database;
    await db.delete(
      'recipes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 分类操作
  Future<List<RecipeCategory>> getCategories() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('categories');
    return List.generate(maps.length, (i) => RecipeCategory.fromJson(maps[i]));
  }

  Future<void> insertRecipeCategory(RecipeCategory category) async {
    final db = await database;
    await db.insert('categories', category.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // 菜单操作
  Future<List<Menu>> getMenus() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('menus');
    return List.generate(maps.length, (i) => Menu.fromJson(maps[i]));
  }

  Future<Menu?> getMenuByDate(String date) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'menus',
      where: 'date = ?',
      whereArgs: [date],
    );
    if (maps.isEmpty) return null;
    return Menu.fromJson(maps.first);
  }

  Future<void> insertMenu(Menu menu) async {
    final db = await database;
    await db.insert('menus', menu.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateMenu(Menu menu) async {
    final db = await database;
    await db.update(
      'menus',
      menu.toJson(),
      where: 'date = ?',
      whereArgs: [menu.date],
    );
  }

  Future<void> deleteMenu(String date) async {
    final db = await database;
    await db.delete(
      'menus',
      where: 'date = ?',
      whereArgs: [date],
    );
  }

  // 成员操作
  Future<List<Member>> getMembers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('members');
    return List.generate(maps.length, (i) => Member.fromJson(maps[i]));
  }

  Future<void> insertMember(Member member) async {
    final db = await database;
    await db.insert('members', member.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMember(String id) async {
    final db = await database;
    await db.delete(
      'members',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 用户操作
  Future<User?> getUser() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('user', limit: 1);
    if (maps.isEmpty) return null;
    return User.fromJson(maps.first);
  }

  Future<void> updateUser(User user) async {
    final db = await database;
    final existing = await db.query('user', limit: 1);
    if (existing.isEmpty) {
      await db.insert('user', user.toJson());
    } else {
      await db.update('user', user.toJson());
    }
  }

  // 设置操作
  Future<String?> getSetting(String key) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (maps.isEmpty) return null;
    return maps.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // 清空所有数据（用于重置）
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('recipes');
    await db.delete('categories');
    await db.delete('menus');
    await db.delete('members');
    await db.delete('user');
    await db.delete('settings');

    // 重新初始化默认数据
    await _initDefaultData(db);
  }

  // 关闭数据库
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}