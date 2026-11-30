import '../models/food_models.dart';

/// 天然食物库。营养值按每 100g 可食部估算，品牌、品种和做法都会影响实际数值。
const List<FoodItem> kFoods = [
  // 谷薯
  FoodItem(id: 'white_rice', name: '白米饭（熟）', category: FoodCategory.staple, calories: 116, protein: 2.6, carbs: 25.9, fat: 0.3, note: '熟重'),
  FoodItem(id: 'brown_rice', name: '糙米饭（熟）', category: FoodCategory.staple, calories: 111, protein: 2.6, carbs: 23.0, fat: 0.9, note: '熟重'),
  FoodItem(id: 'oats', name: '燕麦片（干）', category: FoodCategory.staple, calories: 389, protein: 16.9, carbs: 66.3, fat: 6.9),
  FoodItem(id: 'whole_wheat_bread', name: '全麦面包', category: FoodCategory.staple, calories: 246, protein: 9.9, carbs: 46.4, fat: 3.4),
  FoodItem(id: 'sweet_potato', name: '红薯（蒸）', category: FoodCategory.staple, calories: 86, protein: 1.6, carbs: 20.1, fat: 0.1, aliases: ['地瓜']),
  FoodItem(id: 'purple_sweet_potato', name: '紫薯（蒸）', category: FoodCategory.staple, calories: 82, protein: 1.6, carbs: 19.0, fat: 0.2),
  FoodItem(id: 'potato', name: '土豆（蒸）', category: FoodCategory.staple, calories: 77, protein: 2.0, carbs: 17.0, fat: 0.1, aliases: ['马铃薯']),
  FoodItem(id: 'corn', name: '玉米（煮）', category: FoodCategory.staple, calories: 96, protein: 3.4, carbs: 21.0, fat: 1.5),
  FoodItem(id: 'pasta', name: '意大利面（熟）', category: FoodCategory.staple, calories: 158, protein: 5.8, carbs: 30.9, fat: 0.9, aliases: ['意面']),
  FoodItem(id: 'buckwheat_noodles', name: '荞麦面（熟）', category: FoodCategory.staple, calories: 99, protein: 5.1, carbs: 21.4, fat: 0.1),
  FoodItem(id: 'millet_porridge', name: '小米粥', category: FoodCategory.staple, calories: 46, protein: 1.4, carbs: 8.4, fat: 0.7),
  FoodItem(id: 'steamed_bun', name: '馒头', category: FoodCategory.staple, calories: 223, protein: 7.0, carbs: 47.0, fat: 1.1),
  FoodItem(id: 'yam', name: '山药', category: FoodCategory.staple, calories: 57, protein: 1.9, carbs: 12.4, fat: 0.2),
  FoodItem(id: 'quinoa', name: '藜麦（熟）', category: FoodCategory.staple, calories: 120, protein: 4.4, carbs: 21.3, fat: 1.9),

  // 肉蛋
  FoodItem(id: 'chicken_breast', name: '鸡胸肉', category: FoodCategory.meat, calories: 133, protein: 24.6, carbs: 0.6, fat: 3.2, aliases: ['鸡胸']),
  FoodItem(id: 'chicken_thigh', name: '鸡腿肉（去皮）', category: FoodCategory.meat, calories: 146, protein: 20.3, carbs: 0.0, fat: 6.7),
  FoodItem(id: 'beef_tenderloin', name: '牛里脊', category: FoodCategory.meat, calories: 113, protein: 22.2, carbs: 0.9, fat: 2.3),
  FoodItem(id: 'beef_shank', name: '牛腱子', category: FoodCategory.meat, calories: 103, protein: 20.3, carbs: 1.2, fat: 1.9),
  FoodItem(id: 'pork_tenderloin', name: '猪里脊', category: FoodCategory.meat, calories: 143, protein: 20.2, carbs: 1.5, fat: 6.2),
  FoodItem(id: 'pork_belly', name: '猪五花', category: FoodCategory.meat, calories: 395, protein: 13.2, carbs: 0.0, fat: 37.0),
  FoodItem(id: 'egg', name: '鸡蛋', category: FoodCategory.meat, calories: 143, protein: 12.6, carbs: 1.1, fat: 9.5, aliases: ['水煮蛋', '全蛋']),
  FoodItem(id: 'egg_white', name: '蛋清', category: FoodCategory.meat, calories: 60, protein: 11.6, carbs: 3.1, fat: 0.1, aliases: ['蛋白']),
  FoodItem(id: 'duck_breast', name: '鸭胸肉', category: FoodCategory.meat, calories: 93, protein: 15.0, carbs: 0.5, fat: 3.5),
  FoodItem(id: 'turkey_breast', name: '火鸡胸', category: FoodCategory.meat, calories: 111, protein: 24.0, carbs: 0.0, fat: 1.5),
  FoodItem(id: 'lean_beef_mince', name: '瘦牛肉末', category: FoodCategory.meat, calories: 137, protein: 21.0, carbs: 1.0, fat: 5.5),

  // 水产
  FoodItem(id: 'salmon', name: '三文鱼', category: FoodCategory.seafood, calories: 208, protein: 20.4, carbs: 0.0, fat: 13.4),
  FoodItem(id: 'cod', name: '鳕鱼', category: FoodCategory.seafood, calories: 88, protein: 20.4, carbs: 0.0, fat: 0.5),
  FoodItem(id: 'shrimp', name: '虾仁', category: FoodCategory.seafood, calories: 60, protein: 12.0, carbs: 0.9, fat: 0.8, aliases: ['虾']),
  FoodItem(id: 'tuna', name: '金枪鱼（水浸）', category: FoodCategory.seafood, calories: 116, protein: 26.0, carbs: 0.0, fat: 1.0),
  FoodItem(id: 'sea_bass', name: '鲈鱼', category: FoodCategory.seafood, calories: 105, protein: 18.6, carbs: 0.0, fat: 3.4),
  FoodItem(id: 'hairtail', name: '带鱼', category: FoodCategory.seafood, calories: 127, protein: 17.7, carbs: 3.1, fat: 4.9),
  FoodItem(id: 'clam', name: '蛤蜊', category: FoodCategory.seafood, calories: 62, protein: 10.1, carbs: 2.8, fat: 1.1, aliases: ['花甲']),

  // 豆奶
  FoodItem(id: 'whole_milk', name: '全脂牛奶', category: FoodCategory.dairy, calories: 65, protein: 3.2, carbs: 4.8, fat: 3.6, aliases: ['牛奶']),
  FoodItem(id: 'skim_milk', name: '脱脂牛奶', category: FoodCategory.dairy, calories: 34, protein: 3.4, carbs: 5.0, fat: 0.1),
  FoodItem(id: 'plain_yogurt', name: '无糖酸奶', category: FoodCategory.dairy, calories: 63, protein: 3.5, carbs: 4.7, fat: 3.3, aliases: ['酸奶']),
  FoodItem(id: 'greek_yogurt', name: '希腊酸奶（无糖）', category: FoodCategory.dairy, calories: 59, protein: 10.0, carbs: 3.6, fat: 0.4),
  FoodItem(id: 'soy_milk', name: '无糖豆浆', category: FoodCategory.dairy, calories: 31, protein: 3.0, carbs: 1.2, fat: 1.6, aliases: ['豆浆']),
  FoodItem(id: 'firm_tofu', name: '北豆腐', category: FoodCategory.dairy, calories: 116, protein: 12.2, carbs: 3.8, fat: 6.5, aliases: ['老豆腐']),
  FoodItem(id: 'silken_tofu', name: '嫩豆腐', category: FoodCategory.dairy, calories: 57, protein: 5.7, carbs: 2.4, fat: 2.5),
  FoodItem(id: 'tofu_curd', name: '豆干', category: FoodCategory.dairy, calories: 140, protein: 16.2, carbs: 4.5, fat: 7.4),
  FoodItem(id: 'edamame', name: '毛豆', category: FoodCategory.dairy, calories: 131, protein: 13.1, carbs: 10.5, fat: 5.0),
  FoodItem(id: 'chickpea', name: '鹰嘴豆（熟）', category: FoodCategory.dairy, calories: 164, protein: 8.9, carbs: 27.4, fat: 2.6),

  // 蔬菜
  FoodItem(id: 'broccoli', name: '西兰花', category: FoodCategory.vegetable, calories: 36, protein: 4.1, carbs: 4.3, fat: 0.6),
  FoodItem(id: 'spinach', name: '菠菜', category: FoodCategory.vegetable, calories: 28, protein: 2.6, carbs: 4.5, fat: 0.3),
  FoodItem(id: 'lettuce', name: '生菜', category: FoodCategory.vegetable, calories: 16, protein: 1.4, carbs: 2.1, fat: 0.3),
  FoodItem(id: 'tomato', name: '番茄', category: FoodCategory.vegetable, calories: 18, protein: 0.9, carbs: 3.9, fat: 0.2, aliases: ['西红柿']),
  FoodItem(id: 'cucumber', name: '黄瓜', category: FoodCategory.vegetable, calories: 16, protein: 0.8, carbs: 2.9, fat: 0.2),
  FoodItem(id: 'carrot', name: '胡萝卜', category: FoodCategory.vegetable, calories: 41, protein: 0.9, carbs: 9.6, fat: 0.2),
  FoodItem(id: 'pumpkin', name: '南瓜', category: FoodCategory.vegetable, calories: 23, protein: 0.7, carbs: 5.3, fat: 0.1),
  FoodItem(id: 'asparagus', name: '芦笋', category: FoodCategory.vegetable, calories: 20, protein: 2.2, carbs: 3.9, fat: 0.2),
  FoodItem(id: 'mushroom', name: '香菇', category: FoodCategory.vegetable, calories: 26, protein: 2.2, carbs: 5.2, fat: 0.3),
  FoodItem(id: 'onion', name: '洋葱', category: FoodCategory.vegetable, calories: 40, protein: 1.1, carbs: 9.3, fat: 0.1),
  FoodItem(id: 'bell_pepper', name: '彩椒', category: FoodCategory.vegetable, calories: 26, protein: 1.0, carbs: 6.0, fat: 0.2),
  FoodItem(id: 'baby_cabbage', name: '娃娃菜', category: FoodCategory.vegetable, calories: 13, protein: 1.2, carbs: 2.4, fat: 0.2),
  FoodItem(id: 'eggplant', name: '茄子', category: FoodCategory.vegetable, calories: 25, protein: 1.0, carbs: 5.9, fat: 0.2),

  // 水果
  FoodItem(id: 'apple', name: '苹果', category: FoodCategory.fruit, calories: 53, protein: 0.3, carbs: 13.8, fat: 0.2),
  FoodItem(id: 'banana', name: '香蕉', category: FoodCategory.fruit, calories: 93, protein: 1.1, carbs: 22.0, fat: 0.3),
  FoodItem(id: 'blueberry', name: '蓝莓', category: FoodCategory.fruit, calories: 57, protein: 0.7, carbs: 14.5, fat: 0.3),
  FoodItem(id: 'orange', name: '橙子', category: FoodCategory.fruit, calories: 47, protein: 0.9, carbs: 11.8, fat: 0.1),
  FoodItem(id: 'strawberry', name: '草莓', category: FoodCategory.fruit, calories: 32, protein: 0.7, carbs: 7.7, fat: 0.3),
  FoodItem(id: 'kiwi', name: '猕猴桃', category: FoodCategory.fruit, calories: 61, protein: 1.1, carbs: 14.7, fat: 0.5),
  FoodItem(id: 'avocado', name: '牛油果', category: FoodCategory.fruit, calories: 160, protein: 2.0, carbs: 8.5, fat: 14.7),
  FoodItem(id: 'watermelon', name: '西瓜', category: FoodCategory.fruit, calories: 30, protein: 0.6, carbs: 7.6, fat: 0.2),
  FoodItem(id: 'grape', name: '葡萄', category: FoodCategory.fruit, calories: 69, protein: 0.7, carbs: 18.1, fat: 0.2),
  FoodItem(id: 'pear', name: '梨', category: FoodCategory.fruit, calories: 51, protein: 0.4, carbs: 13.3, fat: 0.1),

  // 坚果油脂
  FoodItem(id: 'peanut', name: '花生仁', category: FoodCategory.nutFat, calories: 574, protein: 25.8, carbs: 16.1, fat: 44.0, aliases: ['花生']),
  FoodItem(id: 'almond', name: '杏仁', category: FoodCategory.nutFat, calories: 579, protein: 21.2, carbs: 21.6, fat: 46.0),
  FoodItem(id: 'walnut', name: '核桃', category: FoodCategory.nutFat, calories: 654, protein: 15.0, carbs: 14.0, fat: 65.0),
  FoodItem(id: 'cashew', name: '腰果', category: FoodCategory.nutFat, calories: 553, protein: 18.2, carbs: 30.2, fat: 43.9),
  FoodItem(id: 'olive_oil', name: '橄榄油', category: FoodCategory.nutFat, calories: 884, protein: 0.0, carbs: 0.0, fat: 100.0),
  FoodItem(id: 'peanut_oil', name: '花生油', category: FoodCategory.nutFat, calories: 899, protein: 0.0, carbs: 0.0, fat: 99.9),
  FoodItem(id: 'flaxseed', name: '亚麻籽', category: FoodCategory.nutFat, calories: 534, protein: 18.3, carbs: 28.9, fat: 42.2),
  FoodItem(id: 'honey', name: '蜂蜜', category: FoodCategory.nutFat, calories: 304, protein: 0.3, carbs: 82.4, fat: 0.0),
  FoodItem(id: 'white_sugar', name: '白砂糖', category: FoodCategory.nutFat, calories: 400, protein: 0.0, carbs: 100.0, fat: 0.0),
  FoodItem(id: 'peanut_butter', name: '花生酱', category: FoodCategory.nutFat, calories: 588, protein: 25.0, carbs: 20.0, fat: 50.0),

  // 其他
  FoodItem(id: 'whey', name: '乳清蛋白粉', category: FoodCategory.other, calories: 400, protein: 80.0, carbs: 8.0, fat: 6.0, aliases: ['蛋白粉']),
  FoodItem(id: 'black_coffee', name: '黑咖啡（无糖）', category: FoodCategory.other, calories: 2, protein: 0.1, carbs: 0.0, fat: 0.0),
  FoodItem(id: 'sparkling_water', name: '无糖气泡水', category: FoodCategory.other, calories: 0, protein: 0.0, carbs: 0.0, fat: 0.0),
];

/// 按 id 查食物，找不到时返回 null。
FoodItem? foodById(String id) {
  for (final food in kFoods) {
    if (food.id == id) return food;
  }
  return null;
}
