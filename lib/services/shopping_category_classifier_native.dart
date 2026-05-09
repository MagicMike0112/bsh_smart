import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class CategoryPrediction {
  final String category;
  final double confidence;
  final String source;

  const CategoryPrediction({
    required this.category,
    required this.confidence,
    required this.source,
  });
}

abstract class ShoppingCategoryEngine {
  Future<CategoryPrediction?> predict(String name);
}

class ShoppingCategoryTextPreprocessor {
  static const Map<String, String> _phraseAliases = {
    // EN variants
    'sparkling water': 'water',
    'soda water': 'water',
    'mineral water': 'water',
    'ground beef': 'beef',
    'beef mince': 'beef',
    'minced beef': 'beef',
    'chicken breast': 'chicken',
    'chicken thigh': 'chicken',
    'pork belly': 'pork',
    'soy sauce': 'sauce',
    'olive oil': 'oil',
    'sunflower oil': 'oil',
    'paper towel': 'paper',
    'toilet paper': 'tissue',
    'dish soap': 'soap',
    'laundry detergent': 'detergent',
    'cat food': 'cat',
    'dog food': 'dog',
    // DE variants
    'mineralwasser': 'wasser',
    'hackfleisch': 'fleisch',
    'hahnchen': 'huhn',
    'haehnchen': 'huhn',
    'sojasosse': 'sosse',
    'olivenol': 'oel',
    'olivenoel': 'oel',
    'toilettenpapier': 'papier',
    'spulmittel': 'seife',
    'spuelmittel': 'seife',
    'katzenfutter': 'katze',
    'hundefutter': 'hund',
    // ZH variants
    '矿泉水': '水',
    '苏打水': '水',
    '牛绞肉': '牛肉',
    '鸡胸肉': '鸡肉',
    '五花肉': '猪肉',
    '生抽': '酱油',
    '老抽': '酱油',
    '橄榄油': '油',
    '抽纸': '纸巾',
    '卷纸': '卫生纸',
    '洗洁精': '清洁剂',
    '洗衣粉': '洗衣液',
    '猫罐头': '猫粮',
    '狗罐头': '狗粮',
  };

  static const Set<String> _stopWords = {
    // Units
    'kg',
    'g',
    'gram',
    'grams',
    'ml',
    'l',
    'liter',
    'litre',
    'oz',
    'lb',
    'pcs',
    'pc',
    'pack',
    'pkg',
    'box',
    'bottle',
    'bag',
    'can',
    'jar',
    'ct',
    'dozen',
    // EN descriptors
    'fresh',
    'organic',
    'low',
    'fat',
    'lowfat',
    'nonfat',
    'skim',
    'whole',
    'unsweetened',
    'sweetened',
    'light',
    'extra',
    'large',
    'small',
    'medium',
    'mini',
    'frozen',
    'raw',
    'cooked',
    'cut',
    'seedless',
    'boneless',
    'skinless',
    // DE descriptors
    'frisch',
    'bio',
    'mager',
    'ohne',
    'zucker',
    'klein',
    'gross',
    // ZH units / descriptors
    '克',
    '千克',
    '公斤',
    '毫升',
    '升',
    '斤',
    '个',
    '包',
    '瓶',
    '盒',
    '袋',
    '新鲜',
    '有机',
    '低脂',
    '无糖',
  };

  static String normalizeName(String name) {
    var value = name.toLowerCase().trim();
    value = value
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll('ß', 'ss');
    value = value.replaceAll(RegExp(r'[，。！？；：（）【】《》、]'), ' ');
    value = value.replaceAll(
      RegExp(r'[\(\)\[\]\{\},.;:!@#\$%\^&\*\-\+=_~/\\|]'),
      ' ',
    );
    value = value.replaceAll(
      RegExp(r'[^a-z0-9\u00c0-\u024f\u4e00-\u9fff\s]'),
      ' ',
    );
    final parts = value.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final filtered = <String>[];
    for (final part in parts) {
      if (_stopWords.contains(part)) continue;
      if (RegExp(r'^\d+(\.\d+)?$').hasMatch(part)) continue;
      filtered.add(part);
    }
    var normalized = filtered.join(' ');
    _phraseAliases.forEach((from, to) {
      if (normalized.contains(from)) {
        normalized = normalized.replaceAll(from, to);
      }
    });
    return normalized;
  }

  static List<String> tokenizeForModel(String normalizedText) {
    final output = <String>[];
    final parts = normalizedText
        .split(RegExp(r'\s+'))
        .where((p) => p.trim().isNotEmpty);
    for (final part in parts) {
      if (RegExp(r'^[\u4e00-\u9fff]+$').hasMatch(part)) {
        output.add(part);
        for (final rune in part.runes) {
          output.add(String.fromCharCode(rune));
        }
      } else {
        output.add(part);
      }
    }
    return output;
  }
}

class ShoppingCategoryClassifier implements ShoppingCategoryEngine {
  static const String modelAssetPath = 'assets/ml/shopping_category_v2.tflite';
  static const String vocabAssetPath = 'assets/ml/shopping_vocab_v2.json';
  static const String fallbackModelAssetPath = 'assets/ml/shopping_category.tflite';
  static const String fallbackVocabAssetPath = 'assets/ml/shopping_vocab.json';
  static const List<String> labels = [
    'produce',
    'dairy',
    'meat',
    'seafood',
    'bakery',
    'frozen',
    'beverage',
    'pantry',
    'snacks',
    'household',
    'pet',
    'general',
  ];

  final String _modelPath;
  final String _vocabPath;
  final int _sequenceLength;

  Interpreter? _interpreter;
  Map<String, int>? _vocab;
  bool _initAttempted = false;
  String? _activeModelPath;
  String? _activeVocabPath;

  static const Map<String, List<String>> _categoryKeywordRules = {
    'produce': [
      'apple', 'banana', 'tomato', 'vegetable', 'fruit', 'lettuce', 'potato', 'onion', 'garlic', 'carrot',
      'broccoli', 'spinach', 'avocado', 'lemon', 'lime', 'orange', 'grape', 'berry', 'pepper',
      '苹果', '香蕉', '番茄', '西红柿', '蔬菜', '水果', '黄瓜', '生菜', '土豆', '洋葱', '大蒜', '胡萝卜',
      '西兰花', '菠菜', '牛油果', '柠檬', '青柠', '橙子', '葡萄', '莓', '辣椒',
      'apfel', 'banane', 'gemuse', 'obst', 'tomate', 'kartoffel', 'zwiebel', 'karotte',
      'brokkoli', 'spinat', 'avocado', 'zitrone', 'orange', 'traube', 'beere', 'paprika',
    ],
    'dairy': [
      'milk', 'yogurt', 'cheese', 'egg', 'butter',
      '牛奶', '酸奶', '奶酪', '芝士', '鸡蛋', '黄油',
      'milch', 'joghurt', 'kaese', 'kase', 'eier', 'butter', 'sahne', 'quark',
    ],
    'meat': [
      'beef', 'pork', 'chicken', 'meat', 'lamb', 'turkey', 'sausage', 'bacon', 'ham',
      '牛肉', '猪肉', '鸡肉', '羊肉',
      '火鸡', '香肠', '培根', '火腿',
      'rind', 'schwein', 'huhn', 'fleisch', 'lamm', 'pute', 'wurst', 'schinken', 'speck',
    ],
    'seafood': [
      'fish', 'salmon', 'shrimp', 'seafood', 'tuna', 'crab', 'mussel', 'squid',
      '鱼', '三文鱼', '虾', '海鲜', '金枪鱼', '螃蟹', '贻贝', '鱿鱼',
      'fisch', 'lachs', 'garnelen', 'meeresfruchte', 'thunfisch', 'krabbe', 'muschel', 'tintenfisch',
    ],
    'bakery': [
      'bread', 'cake', 'flour', 'toast', 'bun', 'bagel', 'croissant', 'pastry',
      '面包', '蛋糕', '面粉', '吐司', '馒头', '贝果', '可颂', '糕点',
      'brot', 'kuchen', 'mehl', 'toast', 'brotchen', 'broetchen', 'bagel', 'croissant', 'gebaeck',
    ],
    'frozen': [
      'frozen', 'ice cream', 'dumpling', 'pizza', 'french fries',
      '冷冻', '速冻', '冰淇淋', '饺子', '披萨', '薯条',
      'tiefkuhl', 'tiefkuehl', 'eis', 'pommes',
    ],
    'beverage': [
      'water', 'juice', 'coffee', 'tea', 'drink', 'soda', 'cola', 'beer', 'wine', 'milk tea',
      '水', '果汁', '咖啡', '茶', '饮料', '可乐', '汽水', '啤酒', '红酒', '奶茶',
      'wasser', 'saft', 'kaffee', 'tee', 'getrank', 'getraenk', 'cola', 'bier', 'wein',
    ],
    'pantry': [
      'rice', 'pasta', 'oil', 'sauce', 'salt', 'sugar', 'flour', 'noodle', 'vinegar', 'soy',
      '大米', '米', '面条', '油', '酱油', '盐', '糖', '调味料', '面粉', '醋',
      'reis', 'nudeln', 'ol', 'oel', 'sosse', 'salz', 'zucker', 'mehl', 'essig', 'soja',
    ],
    'snacks': [
      'snack', 'chips', 'chocolate', 'cookie', 'candy', 'nuts', 'cracker', 'popcorn',
      '零食', '薯片', '巧克力', '饼干', '糖果', '坚果', '爆米花',
      'schokolade', 'keks', 'bonbon', 'nusse', 'nuesse', 'cracker', 'popcorn',
    ],
    'household': [
      'soap', 'paper', 'tissue', 'cleaner', 'detergent', 'toilet', 'trash', 'bleach', 'sponge',
      '肥皂', '纸巾', '卫生纸', '清洁剂', '洗衣液', '垃圾袋', '漂白剂', '海绵',
      'seife', 'papier', 'reinigung', 'waschmittel', 'toilette', 'muell', 'muellbeutel', 'schwamm',
    ],
    'pet': [
      'pet', 'cat', 'dog', 'kibble', 'litter',
      '宠物', '猫粮', '狗粮', '猫', '狗', '猫砂',
      'haustier', 'katze', 'hund', 'tierfutter', 'streu',
    ],
  };

  static const Map<String, String> _tokenAliases = {
    // DE
    'milch': 'milk',
    'joghurt': 'yogurt',
    'kaese': 'cheese',
    'kase': 'cheese',
    'eier': 'egg',
    'huhn': 'chicken',
    'brot': 'bread',
    'kaffee': 'coffee',
    'reis': 'rice',
    'seife': 'soap',
    'apfel': 'apple',
    // ZH
    '牛奶': 'milk',
    '鸡蛋': 'egg',
    '苹果': 'apple',
    '鸡肉': 'chicken',
    '面包': 'bread',
    '咖啡': 'coffee',
    '大米': 'rice',
    '米': 'rice',
    '肥皂': 'soap',
    '猫粮': 'cat',
  };

  ShoppingCategoryClassifier({
    String modelPath = modelAssetPath,
    String vocabPath = vocabAssetPath,
    int sequenceLength = 24,
  }) : _modelPath = modelPath,
       _vocabPath = vocabPath,
       _sequenceLength = sequenceLength;

  @override
  Future<CategoryPrediction?> predict(String name) async {
    final normalized = ShoppingCategoryTextPreprocessor.normalizeName(name);
    if (normalized.isEmpty) return null;

    final ruleCategory = _ruleBasedCategory(normalized);
    if (ruleCategory != null) {
      return CategoryPrediction(
        category: ruleCategory,
        confidence: 0.99,
        source: 'ml',
      );
    }

    final ready = await _ensureReady();
    if (!ready) return null;

    try {
      final tokenIds = _tokenize(normalized);
      if (tokenIds == null) return null;

      final input = [tokenIds];
      final output = [
        List<double>.filled(labels.length, 0),
      ];
      _interpreter!.run(input, output);

      final logits = output.first;
      if (logits.isEmpty) return null;
      final probs = _softmax(logits);
      var bestIdx = 0;
      var bestScore = probs[0];
      for (var i = 1; i < probs.length; i++) {
        if (probs[i] > bestScore) {
          bestScore = probs[i];
          bestIdx = i;
        }
      }

      final category =
          (bestIdx >= 0 && bestIdx < labels.length) ? labels[bestIdx] : 'general';
      return CategoryPrediction(
        category: category,
        confidence: bestScore,
        source: 'ml',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ShoppingCategoryClassifier] predict failed: $e');
      }
      return null;
    }
  }

  String? _ruleBasedCategory(String normalized) {
    final tokens = normalized.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    for (final entry in _categoryKeywordRules.entries) {
      for (final kw in entry.value) {
        if (kw.contains(' ')) {
          if (normalized.contains(kw)) return entry.key;
          continue;
        }
        if (tokens.contains(kw) || normalized.contains(kw)) return entry.key;
      }
    }
    return null;
  }

  Future<bool> _ensureReady() async {
    if (_interpreter != null && _vocab != null) return true;
    if (_initAttempted) return false;
    _initAttempted = true;

    final candidates = <(String, String)>[
      (_modelPath, _vocabPath),
      (fallbackModelAssetPath, fallbackVocabAssetPath),
    ];

    for (final candidate in candidates) {
      try {
        final interpreter = await Interpreter.fromAsset(candidate.$1);
        final raw = await rootBundle.loadString(candidate.$2);
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) {
          interpreter.close();
          continue;
        }
        _interpreter = interpreter;
        _vocab = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
        _activeModelPath = candidate.$1;
        _activeVocabPath = candidate.$2;
        if (kDebugMode) {
          debugPrint(
            '[ShoppingCategoryClassifier] loaded model=$_activeModelPath, '
            'vocab=$_activeVocabPath, vocabSize=${_vocab!.length}',
          );
        }
        return _vocab != null && _interpreter != null;
      } catch (_) {
        continue;
      }
    }

    if (kDebugMode) {
      debugPrint('[ShoppingCategoryClassifier] init failed: no usable model/vocab');
    }
    return false;
  }

  List<int>? _tokenize(String normalized) {
    final vocab = _vocab;
    if (vocab == null) return null;
    final tokens = ShoppingCategoryTextPreprocessor.tokenizeForModel(normalized);
    final padId = vocab['<PAD>'] ?? 0;
    final unkId = vocab['<UNK>'] ?? 1;
    final ids = <int>[];
    for (final token in tokens.take(_sequenceLength)) {
      final canonical = _tokenAliases[token] ?? token;
      ids.add(vocab[canonical] ?? vocab[token] ?? unkId);
    }
    while (ids.length < _sequenceLength) {
      ids.add(padId);
    }
    return ids;
  }

  List<double> _softmax(List<double> logits) {
    var maxValue = logits.first;
    for (final v in logits) {
      if (v > maxValue) maxValue = v;
    }
    final exps = logits.map((v) => math.exp(v - maxValue)).toList();
    final sum = exps.fold<double>(0, (acc, e) => acc + e);
    if (sum <= 0) return List<double>.filled(logits.length, 0);
    return exps.map((e) => e / sum).toList();
  }
}
