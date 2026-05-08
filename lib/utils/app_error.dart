/// Unified error handling utilities for the BSH Smart app.
///
/// Provides a consistent way to handle errors across repositories,
/// services, and UI layers with user-friendly messages.
library;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ================== Custom Exception Types ==================

/// Base class for all app-specific exceptions.
class AppException implements Exception {
  final String message;
  final String? technicalDetail;
  final Object? originalError;

  const AppException(this.message, {this.technicalDetail, this.originalError});

  @override
  String toString() => 'AppException: $message';
}

/// Network/connectivity related errors.
class NetworkException extends AppException {
  const NetworkException(super.message,
      {super.technicalDetail, super.originalError});
}

/// Authentication related errors.
class AuthException extends AppException {
  const AuthException(super.message,
      {super.technicalDetail, super.originalError});
}

/// Data sync related errors.
class SyncException extends AppException {
  const SyncException(super.message,
      {super.technicalDetail, super.originalError});
}

/// Validation errors for user input.
class ValidationException extends AppException {
  const ValidationException(super.message,
      {super.technicalDetail, super.originalError});
}

// ================== Error Message Mapping ==================

/// Maps technical errors to user-friendly messages.
String userFriendlyError(Object error) {
  if (error is AppException) return error.message;

  if (error is AuthException) return error.message;

  // Supabase-specific errors
  final errorStr = error.toString().toLowerCase();

  if (errorStr.contains('socket') ||
      errorStr.contains('connection') ||
      errorStr.contains('network') ||
      errorStr.contains('timeout')) {
    return '网络连接失败，请检查网络后重试。';
  }

  if (errorStr.contains('401') || errorStr.contains('unauthorized')) {
    return '登录已过期，请重新登录。';
  }

  if (errorStr.contains('403') || errorStr.contains('forbidden')) {
    return '没有权限执行此操作。';
  }

  if (errorStr.contains('404') || errorStr.contains('not found')) {
    return '请求的资源不存在。';
  }

  if (errorStr.contains('500') || errorStr.contains('server')) {
    return '服务器暂时不可用，请稍后重试。';
  }

  if (errorStr.contains('rate') || errorStr.contains('limit') || errorStr.contains('429')) {
    return '操作过于频繁，请稍后重试。';
  }

  return '操作失败，请稍后重试。';
}

/// Maps errors to English user-friendly messages.
String userFriendlyErrorEn(Object error) {
  if (error is AppException) return error.message;

  final errorStr = error.toString().toLowerCase();

  if (errorStr.contains('socket') ||
      errorStr.contains('connection') ||
      errorStr.contains('network') ||
      errorStr.contains('timeout')) {
    return 'Network connection failed. Please check your connection and try again.';
  }

  if (errorStr.contains('401') || errorStr.contains('unauthorized')) {
    return 'Your session has expired. Please log in again.';
  }

  if (errorStr.contains('403') || errorStr.contains('forbidden')) {
    return 'You don\'t have permission to perform this action.';
  }

  if (errorStr.contains('404') || errorStr.contains('not found')) {
    return 'The requested resource was not found.';
  }

  if (errorStr.contains('500') || errorStr.contains('server')) {
    return 'Server is temporarily unavailable. Please try again later.';
  }

  return 'Something went wrong. Please try again later.';
}

// ================== Error Handler ==================

/// Executes an async operation with unified error handling.
///
/// Returns `null` if an error occurs (after logging).
/// Use this for operations where failure is non-critical.
Future<T?> safeAsync<T>(
  Future<T> Function() operation, {
  String? context,
  bool logError = true,
}) async {
  try {
    return await operation();
  } catch (e) {
    if (logError) {
      final ctx = context ?? 'Unknown';
      debugPrint('[Error][$ctx] $e');
    }
    return null;
  }
}

/// Executes an async operation and wraps errors in [AppException].
///
/// Re-throws wrapped errors so callers can handle them with
/// [userFriendlyError] at the UI layer.
Future<T> wrapErrors<T>(
  Future<T> Function() operation, {
  String? context,
}) async {
  try {
    return await operation();
  } on AppException {
    rethrow;
  } catch (e) {
    if (e is AuthException) rethrow;

    final msg = 'Operation failed${context != null ? ' ($context)' : ''}';
    debugPrint('[Error][$context] $e');
    throw AppException(msg, originalError: e);
  }
}

/// Logs an error with context and returns a user-friendly message.
///
/// Useful in catch blocks where you want to show a toast/snackbar.
String logAndDescribeError(Object error, {String? context}) {
  final ctx = context ?? 'Unknown';
  debugPrint('[Error][$ctx] $error');
  return userFriendlyError(error);
}
