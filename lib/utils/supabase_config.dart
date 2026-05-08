/// Supabase configuration loaded from environment variables.
///
/// Use `--dart-define-from-file=.env` when running/building:
///   flutter run -d chrome --dart-define-from-file=.env
///   flutter build web --dart-define-from-file=.env
///
/// See .env.example for the expected variable names.

/// Supabase project URL.
/// Falls back to the hardcoded default for development convenience.
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://avsyxlgfqnrknvvbjxul.supabase.co',
);

/// Supabase anonymous (public) key.
const String kSupabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue:
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImF2c3l4bGdmcW5ya252dmJqeHVsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjUzNTk2MjcsImV4cCI6MjA4MDkzNTYyN30.M7FfDZzjYvCt0hSz0W508oSGmzw7tcZ9E5vGyQlnCKY',
);

/// Public base URL for share links (guest shopping lists, etc.).
const String kPublicShareBaseUrl = String.fromEnvironment(
  'PUBLIC_SHARE_BASE_URL',
  defaultValue: 'https://bshpwa.vercel.app',
);

/// Backend API URL for AI-powered features (expiry prediction, recipes).
const String kBackendApiUrl = String.fromEnvironment(
  'BACKEND_API_URL',
  defaultValue: 'https://project-study-bsh.vercel.app',
);
