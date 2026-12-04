# Stark Group VMS - Frontend (Flutter Web)

Web frontend for the Stark Group Vehicle Management System (VMS), built with Flutter Web.

## Features

* Dashboard with fleet summary, document expiry alerts, recent expenses and Refresh
* Vehicle and driver management, driver assignment
* Per-vehicle documents (Registration, Tax Token, Fitness Certificate, Insurance, Route Permit, Driving License) with expiry dates
* Per-vehicle expenses by category with a Cost by Category breakdown
* Quick actions on the dashboard: Add Expense, Add Document

## Prerequisites

* Flutter SDK (Dart 3.5 or newer) installed and in PATH (flutter --version)
* Google Chrome or Edge
* Backend running on http://localhost:9001 (see the backend repository README)

## Run

```powershell
flutter pub get
flutter run -d chrome
```

The API base URL can be changed in lib/config/api_config.dart.

## Login (demo credentials)

* Admin: admin / admin123
* User: user / user123
