# 🍎 BSH Smart Food Home

A sustainable food management PWA built with Flutter and Supabase. Track your kitchen inventory, reduce food waste, and make smarter meal decisions.

## ✨ Features

- **📦 Inventory Management** — Add, edit, and organize food items across fridge, freezer, and pantry
- **⏰ Expiry Tracking** — AI-powered expiry prediction with 3-day advance notifications
- **🍳 Recipe Recommendations** — Smart recipe suggestions based on expiring ingredients
- **🛒 Shopping List** — Shared shopping lists with guest access via QR/link
- **👨‍👩‍👧‍👦 Family Sharing** — Collaborative household with invite codes and real-time sync
- **🌍 Multi-Language** — English, 中文, Deutsch
- **📊 Impact Dashboard** — Track money saved, CO₂ reduced, and food waste prevented
- **📅 Meal Planning** — Weekly cooking calendar with drag-and-drop
- **🔔 Smart Notifications** — Lunch/dinner reminders with snooze support
- **🌙 Dark Mode** — Full light/dark theme support
- **📷 Camera Scanning** — Receipt and fridge photo recognition
- **🎙️ Voice Input** — Speech-to-text for quick item entry

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter 3.2+ (Web/PWA) |
| Backend | Supabase (PostgreSQL + Auth + Realtime) |
| State | Provider |
| Storage | Supabase + SharedPreferences (offline cache) |
| Hosting | Vercel (PWA) |
| i18n | Flutter intl (ARB files) |

## 🚀 Local Development

### Prerequisites

- Flutter SDK ≥ 3.2.0
- Dart SDK ≥ 3.2.0
- A Supabase project (free tier works)

### Setup

```bash
# Clone the repo
git clone <repo-url>
cd bsh_smart

# Install dependencies
flutter pub get

# Create your environment file
cp .env.example .env
# Edit .env with your Supabase credentials

# Run on web
flutter run -d chrome

# Or build for production
flutter build web --release
```

### Environment Variables

Copy `.env.example` to `.env` and fill in:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
PUBLIC_SHARE_BASE_URL=https://your-pwa-domain.vercel.app
```

> ⚠️ Never commit `.env` — it's already in `.gitignore`.

## 🚢 Deployment (Vercel PWA)

```bash
# Build for web
flutter build web --release

# The output in build/web/ can be deployed to Vercel
# vercel.json is already configured for SPA routing
```

Vercel configuration (`vercel.json`) handles SPA fallback routing automatically.

## 📁 Project Structure

```
lib/
├── main.dart                 # App entry point, theme, providers
├── l10n/                     # Localization (EN, ZH, DE)
├── models/                   # Data models (FoodItem, ShoppingItem, etc.)
├── repositories/             # Data layer (Supabase + offline cache)
├── screens/                  # UI pages
│   ├── inventory_page.dart   # Main inventory view
│   ├── shopping_list_page.dart
│   ├── today_page.dart       # Daily dashboard
│   └── ...
├── services/                 # Business logic services
│   ├── notification_service.dart
│   ├── expiry_service.dart
│   └── archive_service.dart
├── utils/                    # Helpers and config
│   ├── supabase_config.dart  # Environment-based Supabase config
│   ├── impact_calculator.dart
│   └── ...
└── widgets/                  # Reusable UI components
```

## 📸 Screenshots

> Screenshots coming soon. Run the app locally to see the UI.

## 📄 License

This project is part of a BSH (Bosch Siemens Hausgeräte) study project at TUM.
