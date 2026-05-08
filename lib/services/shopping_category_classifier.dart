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
    return filtered.join(' ');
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
  static const String modelAssetPath = 'assets/ml/shopping_category.tflite';
  static const String vocabAssetPath = 'assets/ml/shopping_vocab.json';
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

  static const Map<String, List<String>> _categoryKeywordRules = {
    'produce': [
      'apple', 'banana', 'tomato', 'vegetable', 'fruit', 'lettuce', 'potato', 'onion', 'garlic', 'carrot',
      '苹果', '香蕉', '番茄', '西红柿', '蔬菜', '水果', '黄瓜', '生菜', '土豆', '洋葱', '大蒜', '胡萝卜',
      'apfel', 'banane', 'gemuse', 'obst', 'tomate', 'kartoffel', 'zwiebel', 'karotte',
    ],
    'dairy': [
      'milk', 'yogurt', 'cheese', 'egg', 'butter',
      '牛奶', '酸奶', '奶酪', '芝士', '鸡蛋', '黄油',
      'milch', 'joghurt', 'kaese', 'kase', 'eier', 'butter',
    ],
    'meat': [
      'beef', 'pork', 'chicken', 'meat', 'lamb',
      '牛肉', '猪肉', '鸡肉', '羊肉',
      'rind', 'schwein', 'huhn', 'fleisch', 'lamm',
    ],
    'seafood': [
      'fish', 'salmon', 'shrimp', 'seafood', 'tuna',
      '鱼', '三文鱼', '虾', '海鲜', '金枪鱼',
      'fisch', 'lachs', 'garnelen', 'meeresfruchte', 'thunfisch',
    ],
    'bakery': [
      'bread', 'cake', 'flour',
      '面包', '蛋糕', '面粉', '吐司',
      'brot', 'kuchen', 'mehl',
    ],
    'frozen': [
      'frozen', 'ice cream', 'dumpling', 'pizza',
      '冷冻', '速冻', '冰淇淋', '饺子', '披萨',
      'tiefkuhl', 'tiefkuehl', 'eis',
    ],
    'beverage': [
      'water', 'juice', 'coffee', 'tea', 'drink',
      '水', '果汁', '咖啡', '茶', '饮料', '可乐',
      'wasser', 'saft', 'kaffee', 'tee', 'getrank', 'getraenk',
    ],
    'pantry': [
      'rice', 'pasta', 'oil', 'sauce', 'salt', 'sugar',
      '大米', '米', '面条', '油', '酱油', '盐', '糖', '调味料',
      'reis', 'nudeln', 'ol', 'oel', 'sosse', 'salz', 'zucker',
    ],
    'snacks': [
      'snack', 'chips', 'chocolate', 'cookie', 'candy', 'nuts',
      '零食', '薯片', '巧克力', '饼干', '糖果', '坚果',
      'schokolade', 'keks', 'bonbon', 'nusse', 'nuesse',
    ],
    'household': [
      'soap', 'paper', 'tissue', 'cleaner', 'detergent',
      '肥皂', '纸巾', '卫生纸', '清洁剂', '洗衣液', '垃圾袋',
      'seife', 'papier', 'reinigung', 'waschmittel',
    ],
    'pet': [
      'pet', 'cat', 'dog', 'kibble',
      '宠物', '猫粮', '狗粮', '猫', '狗',
      'haustier', 'katze', 'hund', 'tierfutter',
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
    int sequenceLength = 16,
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

    try {
      _interpreter = await Interpreter.fromAsset(_modelPath);
      final raw = await rootBundle.loadString(_vocabPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;
      _vocab = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      return _vocab != null && _interpreter != null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ShoppingCategoryClassifier] init failed: $e');
      }
      return false;
    }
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
