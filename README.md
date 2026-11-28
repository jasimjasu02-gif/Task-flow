# TaskFlow

A modern, responsive Flutter task management application built with **Material 3**, **Provider** state management, and REST API integration via **JSONPlaceholder**.

---

## Features

- **Task Dashboard**: Dynamic summary cards for **Total**, **Pending**, and **Completed** tasks.
- **Live Search & Filtering**: Instant search by task title and filter chips for **All**, **Pending**, and **Completed** tasks.
- **Full CRUD Operations**:
  - **Create**: Add new tasks with inline form validation (required, trimmed, 3–100 characters).
  - **Read**: Fetch tasks from the REST API with pull-to-refresh (`RefreshIndicator`), loading, error + retry, and empty states.
  - **Update**: Edit existing task titles (preserving `id`, `userId`, and `completed` status) and toggle task completion directly from the dashboard.
  - **Delete**: Remove tasks with a confirmation dialog.
- **Responsive Design**: Adaptive layout across mobile (`360px`–`390px`), tablet (`768px`), and centered desktop (`1366px+`) viewports.
- **Resilient State Management**: Duplicate-submission prevention (`isSubmitting`), request timeouts, HTTP status validation, and safe error handling that preserves local state on failed API calls.

---

## Technologies Used

- **Flutter** & **Dart** (`sdk: ^3.11.0`)
- **Material 3** (`useMaterial3: true`, deep purple light theme)
- **State Management**: [`provider`](https://pub.dev/packages/provider) (`^6.1.5+1`)
- **Networking**: [`http`](https://pub.dev/packages/http) (`^1.6.0`)
- **Linting & Testing**: `flutter_lints`, `flutter_test`

---

## Project Folder Structure

```text
lib/
├── main.dart                         # App entry point, MultiProvider setup, Material 3 theme
├── models/
│   └── task_model.dart               # TaskModel with fromJson, toJson, and copyWith
├── providers/
│   └── task_provider.dart            # ChangeNotifier managing tasks, loading, and errors
├── screens/
│   ├── home_screen.dart              # Main responsive TaskFlow dashboard
│   └── add_edit_task_screen.dart     # Add & Edit task form with validation
├── services/
│   └── api_service.dart              # HTTP client for JSONPlaceholder REST endpoints
├── utils/                            # Shared utility helpers (reserved for future utilities)
└── widgets/
    ├── empty_state.dart              # Reusable empty and error state component
    ├── task_card.dart                # Reusable task item card
    └── task_summary_card.dart        # Summary metric cards (Total, Pending, Completed)

test/
├── add_edit_task_screen_test.dart    # Validation, Add/Edit flows, error & duplicate-submit tests
├── api_service_test.dart             # Unit tests for ApiService using MockClient
├── home_screen_test.dart             # Dashboard loading, error, empty, filter, search, delete tests
├── responsive_crud_test.dart         # Responsive (360–1366px) & end-to-end CRUD integration tests
├── task_model_test.dart              # Unit tests for TaskModel serialization
├── task_provider_test.dart           # Unit tests for TaskProvider state transitions
└── widget_test.dart                  # Root TaskFlowApp smoke test
```

---

## API Endpoint & Integration Details

- **Base URL**: `https://jsonplaceholder.typicode.com`
- **Endpoints**:
  - `GET /todos?_limit=20` — Fetch initial list of up to 20 tasks
  - `POST /todos` — Create a new task
  - `PUT /todos/{id}` — Update an existing task (title or completion status)
  - `DELETE /todos/{id}` — Delete a task by ID
- **Reliability**:
  - 15-second request timeout per call
  - HTTP `2xx` status validation with `ApiException`
  - Safe JSON type validation and centralized error handling in `ApiService`

---

## JSONPlaceholder Mock API Limitations

> **Note**: [JSONPlaceholder](https://jsonplaceholder.typicode.com/) is a fake/mock REST API for testing and prototyping.
> - `POST`, `PUT`, and `DELETE` requests return simulated `2xx` responses, **but changes are not persisted on the server**.
> - `TaskProvider` updates the in-memory task list from the API responses so the UI reflects your changes during the session.
> - Triggering a pull-to-refresh (`GET /todos?_limit=20`) reloads the original 20 mock tasks from JSONPlaceholder.

---

## Setup & Installation

1. **Prerequisites**:
   - [Flutter SDK](https://docs.flutter.dev/get-started/install) installed and on your `PATH`
   - Chrome, Android emulator, or desktop target configured

2. **Clone & Install Dependencies**:
   ```bash
   git clone https://github.com/<your-username>/taskflow.git
   cd taskflow
   flutter pub get
   ```

---

## Running the Application

Run on Chrome:
```bash
flutter run -d chrome
```

Run on an available mobile/desktop device:
```bash
flutter devices
flutter run
```

---

## Testing & Static Analysis

Run static analysis:
```bash
flutter analyze
```

Run the full test suite:
```bash
flutter test
```

---

## Screenshots

| Mobile Dashboard | Desktop Dashboard | Add / Edit Task |
| --- | --- | --- |
| _[Placeholder: Mobile Dashboard Screenshot]_ | _[Placeholder: Desktop Dashboard Screenshot]_ | _[Placeholder: Add / Edit Task Screenshot]_ |
