# SpendSnap - Personal Finance Tracker

SpendSnap is a Flutter personal finance app for tracking income, expenses, budgets, goals, and spending insights with Firebase-backed sync.

## Features

Core features:
- Firebase Authentication with email/password login and signup.
- Firestore-backed transactions for income and expenses.
- Expense categorization across food, transport, shopping, bills, health, entertainment, education, and other categories.
- Monthly budget manager with category limits, near-limit alerts, and over-budget alerts.
- Analytics dashboard with a 6-month income vs expense chart and category spending chart.
- Provider-based state management with separated UI, provider, model, and service layers.

Extensions beyond the base brief:
- Financial Health Score: a rule-based scoring engine using savings rate, budget compliance, and spending diversity.
- Financial Goals: users can create savings goals, update saved progress, and see monthly savings guidance.
- Bank Import Review: a bank-feed simulation screen that classifies imported statement rows before adding them as transactions. A real bank API can replace `BankImportService` when an approved provider API is available.
- Offline fallback: `shared_preferences` stores the last known balance per user for graceful Firestore failure messaging.

## User Flows

1. Sign up or log in.
2. Add income and expenses manually, or open Bank Import from the dashboard sync icon.
3. Set monthly budgets from the Budget tab.
4. Review charts and the Financial Health Score in Analytics.
5. Create savings goals from the Goals tab and update progress over time.

Empty states are present for transactions, charts, and goals. Invalid transaction and budget input is rejected. Firestore stream errors surface a no-internet/offline fallback message.

## Architecture

```text
lib/
  main.dart
  models/
    budget.dart
    financial_goal.dart
    transaction.dart
  providers/
    auth_provider.dart
    finance_provider.dart
  screens/
    add_transaction_screen.dart
    analytics_screen.dart
    bank_import_screen.dart
    budget_screen.dart
    goals_screen.dart
    home_screen.dart
    login_screen.dart
    profile_screen.dart
    splash_screen.dart
  services/
    bank_import_service.dart
  utils/
    app_theme.dart
    helpers.dart
  widgets/
    budget_progress_bar.dart
    glass_card.dart
    transaction_card.dart
```

State management:
- `AuthProvider` owns Firebase Auth state and user profile loading.
- `FinanceProvider` owns Firestore streams, computed finance metrics, budgets, goals, and offline cache.
- Screens consume provider state; Firestore access stays out of the UI layer.
- Local `setState()` is used only for temporary UI state such as selected tabs, form switches, and chart touches.

## Data Models

Firestore collections:

```json
transactions: {
  "userId": "uid",
  "title": "Dinner",
  "amount": 350.0,
  "type": "expense",
  "category": "Food",
  "date": "Timestamp",
  "note": "optional"
}
```

```json
budgets: {
  "userId": "uid",
  "category": "Food",
  "limit": 2000.0,
  "month": 5,
  "year": 2026
}
```

```json
goals: {
  "userId": "uid",
  "title": "Laptop",
  "targetAmount": 60000.0,
  "savedAmount": 15000.0,
  "targetDate": "Timestamp",
  "iconName": "laptop",
  "createdAt": "Timestamp"
}
```

## Custom Logic

`SpendingScoreEngine` in `lib/utils/helpers.dart` calculates a 0-100 Financial Health Score:

| Factor | Weight | Rule |
| --- | --- | --- |
| Savings Rate | 30 pts | `(income - expense) / income` maps to 0, 10, 20, or 30 points |
| Budget Compliance | 40 pts | Categories under 80 percent get full credit; 80-100 percent get half credit |
| Spending Diversity | 30 pts | Penalizes one category dominating monthly expense |

Goal planning logic in `FinancialGoal` calculates:
- Progress percentage.
- Remaining target amount.
- Days left.
- Monthly savings required.
- At-risk status for low-progress goals close to deadline.

Bank import logic in `BankImportService` classifies statement text into app categories before import.

## Insight Layer

SpendSnap answers:
- "Am I spending more than I earn this month?" via dashboard balance and charts.
- "Which category is hurting my budget?" via category spend chart and budget bars.
- "How healthy are my habits?" via the Financial Health Score breakdown.
- "How much should I save monthly for goals?" via the Goals insight card.

## Firebase Setup

1. Create a Firebase project.
2. Enable Authentication -> Email/Password.
3. Create Firestore Database.
4. Add Android/iOS apps and place Firebase config files.
5. Run `flutterfire configure` if your environment supports FlutterFire CLI.

For web runs without a generated `lib/firebase_options.dart`, pass your Firebase
web app values as Dart defines:

```bash
flutter run -d chrome \
  --dart-define=FIREBASE_API_KEY=your-api-key \
  --dart-define=FIREBASE_APP_ID=your-app-id \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id \
  --dart-define=FIREBASE_PROJECT_ID=your-project-id \
  --dart-define=FIREBASE_AUTH_DOMAIN=your-project.firebaseapp.com \
  --dart-define=FIREBASE_STORAGE_BUCKET=your-project.appspot.com
```

Suggested Firestore rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    match /transactions/{docId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
    match /budgets/{docId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
    match /goals/{docId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
  }
}
```

## Setup

```bash
flutter pub get
flutter run
flutter test
flutter build apk --release
```

The APK output is normally generated at `build/app/outputs/flutter-apk/app-release.apk`.

## Testing

Current tests include:
- Spending score scoring branches.
- Goal progress and at-risk calculations.
- Bank import categorization.
- Currency/date/category helpers.
- Widget tests for reusable cards and budget progress states.

Manual testing checklist:
- Sign up, sign out, and log back in.
- Add income and expense transactions.
- Try invalid empty title and zero amount.
- Set a category budget, then add enough expense to trigger near-limit and over-budget states.
- Import selected demo bank rows.
- Create a goal, update saved progress, and delete it.
- Open the app with Firestore unavailable after a previous sync and confirm fallback messaging.

## Design System

The app uses a custom dark theme:
- Primary: `#6C63FF`
- Income: `#00D4AA`
- Expense: `#FF6B6B`
- Warning: `#FFC300`
- Background: `#0D0D1A`
- Surface/card layers: `#1A1A2E`, `#1E1E35`

Reusable widgets:
- `GlassCard`
- `GradientCard`
- `TransactionCard`
- `BudgetProgressBar`

Micro-interactions:
- Splash scale/fade animation.
- Animated balance, budget bars, health score ring, and chart touch feedback.
- Swipe-to-delete for transactions and goals.

## AI Usage Disclosure

AI assistance was used for implementation support, refactoring, and documentation drafting. Manual project ownership is reflected in the custom finance scoring logic, goal planning logic, bank import categorization rules, Firebase data model decisions, and UI flow integration.
