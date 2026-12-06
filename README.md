# Budget Planner

A Flutter personal-finance app for tracking monthly income and expenses, managing receipt images, converting PKR to other currencies, and viewing forex market sentiment.

## Features

- **Supabase authentication** — create an account, sign in, reset a password, and sign out.
- **Monthly budget dashboard** — add income and expense transactions, view monthly totals and balance, and review recent activity.
- **Receipt manager** — pick an image from the gallery or camera, store it in Supabase Storage, and view or delete uploaded receipts.
- **Currency converter** — convert PKR to USD, EUR, GBP, AED, and SAR using current rates from [ExchangeRate-API](https://www.exchangerate-api.com/).
- **Forex sentiment** — browse trader and technical sentiment data from RapidAPI.
- **Dark interface** designed for mobile and responsive layouts.

## Built with

- Flutter and Dart
- Supabase Auth, Database, and Storage
- Dio for HTTP requests
- RapidAPI for forex sentiment
- ExchangeRate-API for currency rates

## Requirements

- Flutter SDK compatible with the Dart constraint in [`pubspec.yaml`](pubspec.yaml)
- Android Studio or VS Code with the Flutter and Dart extensions
- A Supabase project
- A RapidAPI account and subscription for the Forex API used by this app

## Getting started

1. Clone the repository and enter the project folder:

   ```powershell
   git clone https://github.com/KanYousaf/Lecture-09-11-Flutter2026.git
   cd Lecture-09-11-Flutter2026
   ```

2. Create your local environment file from the example:

   ```powershell
   Copy-Item .env.example .env
   ```

3. Set the values in `.env`:

   ```dotenv
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_ANON_KEY=your-supabase-publishable-or-anon-key
   RAPIDAPI_KEY=your-rapidapi-key
   ```

   `SUPABASE_URL` and `SUPABASE_ANON_KEY` are available in your Supabase project's API settings. Get `RAPIDAPI_KEY` from your RapidAPI account after subscribing to the Forex API configured by the app.

4. Configure the Supabase database and Storage bucket as described below.

5. Fetch packages and run the app:

   ```powershell
   flutter pub get
   flutter run
   ```

The app loads `.env` at startup and bundles it as an asset. Create this file before building or running the app. `.env` is intentionally ignored by Git; do not commit real credentials.

## Supabase setup

The app expects the following backend resources:

### Database tables

Create a `public.transactions` table with these columns:

| Column | Type | Requirements |
| --- | --- | --- |
| `id` | `uuid` | Primary key; generate a default UUID |
| `user_id` | `uuid` | References `auth.users.id` |
| `title` | `text` | Required |
| `amount` | `numeric` | Required and greater than zero |
| `category` | `text` | Required |
| `type` | `text` | `income` or `expense` |
| `transaction_date` | `timestamptz` | Required; default to the current time |

Create a `public.receipts` table with these columns:

| Column | Type | Requirements |
| --- | --- | --- |
| `id` | `uuid` | Primary key; generate a default UUID |
| `user_id` | `uuid` | References `auth.users.id` |
| `file_name` | `text` | Required |
| `file_path` | `text` | Required |
| `created_at` | `timestamptz` | Default to the current time |

Enable row-level security (RLS) on both tables. Add policies so authenticated users can only read, insert, or delete rows whose `user_id` matches `auth.uid()`. The app reads and inserts transactions, and reads, inserts, and deletes receipts.

### Receipt storage

Create a **private** Supabase Storage bucket named `budget-receipts`. Add Storage policies that allow authenticated users to select, insert, and delete objects only when the first folder in the object name is their auth user ID. Receipt object paths use this format:

```text
<auth-user-id>/<generated-file-name>.jpg
```

The app creates signed URLs to display private receipt images.

## Running checks

Run the analyzer and Flutter tests with:

```powershell
flutter analyze
flutter test
```

## Project layout

```text
lib/
  auth/       Sign-in and account-registration screens
  screens/    Budget dashboard, receipt manager, and forex sentiment
  services/   Forex API client
  main.dart   App entry point and Supabase initialization
test/         Flutter widget tests
```

## Security notes

- Never commit `.env`, API keys, passwords, or Supabase service-role keys.
- The Supabase publishable/anon key is intended for client apps, but it does not replace database security. Enable RLS and use user-scoped policies for all tables and Storage objects.
- The RapidAPI key is used by the client app. For a production release, consider proxying third-party API requests through a trusted backend so the key is not shipped in the app.

## License

No license has been specified yet. Add a `LICENSE` file before redistributing this project.
