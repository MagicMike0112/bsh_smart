import '../models/food_item.dart';

/// Provides local expiry date prediction based on food category and storage.
///
/// This is a rule-based fallback when the AI prediction service is unavailable.
/// For AI-powered predictions, use [InventoryRepository.predictExpiryDate].
class ExpiryService {
  /// Predicts the expiry date based on storage location and optional metadata.
  ///
  /// [category] — Food category (e.g., 'dairy', 'meat', 'produce').
  /// [location] — Where the item is stored (fridge, freezer, pantry).
  /// [purchased] — When the item was purchased.
  /// [openDate] — When the item was first opened (reduces shelf life by 30%).
  /// [bestBefore] — Manufacturer's best-before date, if available.
  DateTime predictExpiry(String? category, StorageLocation location, DateTime purchased, {DateTime? openDate, DateTime? bestBefore}) {
    int days = 7;
    if (location == StorageLocation.freezer) {
      days = 90;
    } else if (location == StorageLocation.pantry) {
      days = 14;
    } else if (location == StorageLocation.fridge) {
      days = 5;
    }

    if (bestBefore != null) {
      final ruleDate = purchased.add(Duration(days: days));
      if (ruleDate.isAfter(bestBefore)) return bestBefore;
      return ruleDate;
    }
    if (openDate != null) {
      days = (days * 0.7).round();
      return openDate.add(Duration(days: days));
    }
    return purchased.add(Duration(days: days));
  }
}
