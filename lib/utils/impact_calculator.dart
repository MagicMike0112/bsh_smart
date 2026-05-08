// lib/utils/impact_calculator.dart

class ImpactFactors {
  final double pricePerKg;
  final double co2PerKg;

  const ImpactFactors(this.pricePerKg, this.co2PerKg);
}

class ImpactCalculator {
  static final Map<String, ImpactFactors> _categoryFactors = {
    'general': const ImpactFactors(4.0, 1.2),
    'fruit': const ImpactFactors(3.0, 0.4),
    'vegetable': const ImpactFactors(2.5, 0.4),
    'bakery': const ImpactFactors(4.0, 0.8),
    'seafood': const ImpactFactors(20.0, 10.0),
    'beverage': const ImpactFactors(2.0, 0.5),
  };

  static final Map<String, ImpactFactors> _keywordFactors = {
    'steak': const ImpactFactors(30.0, 60.0),
    'burger': const ImpactFactors(15.0, 40.0),
    'bacon': const ImpactFactors(12.0, 8.0),
    'ham': const ImpactFactors(12.0, 7.0),
    'turkey': const ImpactFactors(9.0, 6.0),
    'duck': const ImpactFactors(12.0, 7.0),
    'sausage': const ImpactFactors(10.0, 6.5),

    'salmon': const ImpactFactors(22.0, 12.0),
    'tuna': const ImpactFactors(18.0, 10.0),
    'prawn': const ImpactFactors(25.0, 18.0),
    'fish': const ImpactFactors(15.0, 8.0),

    'cheddar': const ImpactFactors(12.0, 21.0),
    'mozzarella': const ImpactFactors(11.0, 19.0),
    'butter': const ImpactFactors(10.0, 12.0),
    'milk': const ImpactFactors(1.5, 3.0),
    'yogurt': const ImpactFactors(3.0, 2.5),
    'cream': const ImpactFactors(6.0, 4.0),

    'tempeh': const ImpactFactors(5.0, 2.5),
    'lentil': const ImpactFactors(3.0, 0.9),
    'chickpea': const ImpactFactors(3.0, 0.8),
    'hummus': const ImpactFactors(6.0, 1.5),
    'almond': const ImpactFactors(12.0, 0.7),

    'pasta': const ImpactFactors(2.0, 1.5),
    'noodle': const ImpactFactors(2.5, 1.5),
    'bread': const ImpactFactors(3.0, 0.8),
    'toast': const ImpactFactors(3.0, 0.8),
    'bagel': const ImpactFactors(4.0, 0.9),
    'oat': const ImpactFactors(2.0, 0.9),
    'cereal': const ImpactFactors(5.0, 2.0),
    'flour': const ImpactFactors(1.5, 0.6),

    'apple': const ImpactFactors(2.5, 0.4),
    'banana': const ImpactFactors(1.8, 0.8),
    'orange': const ImpactFactors(2.0, 0.5),
    'grape': const ImpactFactors(4.0, 1.0),
    'strawberry': const ImpactFactors(8.0, 1.5),
    'blueberry': const ImpactFactors(12.0, 1.5),
    'lemon': const ImpactFactors(3.0, 0.5),
    'lime': const ImpactFactors(3.0, 0.5),
    'melon': const ImpactFactors(2.0, 0.5),
    'watermelon': const ImpactFactors(1.5, 0.4),

    'lettuce': const ImpactFactors(3.0, 0.5),
    'spinach': const ImpactFactors(4.0, 0.5),
    'kale': const ImpactFactors(4.0, 0.5),
    'onion': const ImpactFactors(1.5, 0.4),
    'garlic': const ImpactFactors(6.0, 0.6),
    'pepper': const ImpactFactors(4.0, 1.0),
    'broccoli': const ImpactFactors(3.0, 0.5),
    'cucumber': const ImpactFactors(2.0, 0.8),
    'mushroom': const ImpactFactors(6.0, 1.5),

    'tea': const ImpactFactors(10.0, 2.0),
    'beer': const ImpactFactors(3.0, 1.0),
    'wine': const ImpactFactors(8.0, 1.5),
    'juice': const ImpactFactors(3.0, 1.0),
    'soda': const ImpactFactors(1.5, 0.5),
    'chip': const ImpactFactors(8.0, 2.5),
    'cookie': const ImpactFactors(6.0, 2.0),
    'cake': const ImpactFactors(8.0, 2.0),
    'olive oil': const ImpactFactors(8.0, 4.5),
  };

  static ImpactFactors calculate(String name, String? category, double quantity, String unit) {
    double weightInKg = _normalizeToKg(quantity, unit, name);

    ImpactFactors factors = _findBestMatch(name, category);

    return ImpactFactors(
      weightInKg * factors.pricePerKg,
      weightInKg * factors.co2PerKg,
    );
  }

  static ImpactFactors _findBestMatch(String name, String? category) {
    final lowerName = name.toLowerCase();
    
    for (final key in _keywordFactors.keys) {
      if (lowerName.contains(key)) {
        return _keywordFactors[key]!;
      }
    }

    if (category != null) {
      final lowerCat = category.toLowerCase();
      for (final key in _categoryFactors.keys) {
        if (lowerCat.contains(key)) {
          return _categoryFactors[key]!;
        }
      }
    }

    return _categoryFactors['general']!;
  }

  static double _normalizeToKg(double qty, String unit, String name) {
    final u = unit.toLowerCase().trim();
    final n = name.toLowerCase();

    if (u == 'kg') return qty;
    if (u == 'g') return qty / 1000.0;
    if (u == 'mg') return qty / 1000000.0;
    if (u == 'lb' || u == 'lbs') return qty * 0.453592;
    if (u == 'oz') return qty * 0.0283495;

    if (u == 'l') return qty;
    if (u == 'ml') return qty / 1000.0;
    if (u == 'cl') return qty / 100.0;
    if (u == 'cup' || u == 'cups') return qty * 0.24; // ~240ml
    if (u == 'tbsp') return qty * 0.015;
    if (u == 'tsp') return qty * 0.005;
    
    if (u == 'pcs' || u == 'item' || u == 'unit' || u == '') {
      if (n.contains('watermelon') || n.contains('pumpkin')) return qty * 4.0;
      if (n.contains('melon') || n.contains('chicken')) return qty * 1.5;
      
      if (n.contains('cabbage') || n.contains('lettuce') || n.contains('cauliflower') || n.contains('pineapple')) return qty * 0.8;
      if (n.contains('milk') || n.contains('juice') || n.contains('wine') || n.contains('bottle')) return qty * 1.0; 

      if (n.contains('apple') || n.contains('orange') || n.contains('pear') || n.contains('peach') || n.contains('potato') || n.contains('onion')) return qty * 0.15;
      if (n.contains('banana') || n.contains('cucumber') || n.contains('carrot')) return qty * 0.12;

      if (n.contains('egg')) return qty * 0.06;
      if (n.contains('kiwi') || n.contains('lemon') || n.contains('lime') || n.contains('plum')) return qty * 0.08;
      if (n.contains('garlic') || n.contains('ginger')) return qty * 0.05;

      return qty * 0.1;
    }

    if (u == 'pack' || u == 'bag' || u == 'box') {
      if (n.contains('tea') || n.contains('coffee')) return qty * 0.25; // 250g
      return qty * 0.5;
    }

    return qty;
  }
}

