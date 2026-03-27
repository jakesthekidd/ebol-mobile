# EBOL Mobile

A Flutter prototype for the EBOL workflow management platform.

## Live Demo

Deployed via GitHub Pages — link will appear here once the repo is set up and the first push to `main` triggers the CI/CD pipeline.

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (≥ 3.19.x)
- [Git](https://git-scm.com)
- A GitHub account

### Setup

```bash
# Clone the repo
git clone https://github.com/YOUR_USERNAME/ebol-mobile.git
cd ebol-mobile

# Install dependencies
flutter pub get

# Run on a connected device or simulator
flutter run

# Run on Chrome (web)
flutter run -d chrome
```

### Build for Web

```bash
flutter build web --release
```

## Project Structure

```
lib/
├── app/
│   ├── router/        # go_router navigation
│   └── theme/         # Colors, text styles, ThemeData
├── core/
│   ├── constants/     # App-wide constants
│   ├── extensions/    # BuildContext, String, etc. extensions
│   ├── utils/         # Pure utility functions
│   └── widgets/       # Shared reusable widgets
├── features/
│   ├── splash/        # Splash screen
│   ├── onboarding/    # Onboarding flow
│   └── dashboard/     # Main dashboard
└── shared/
    ├── models/        # Shared data models
    └── services/      # Shared services (auth, storage, etc.)
```

Each feature follows this internal structure:
```
feature/
├── data/              # Repositories, API clients, DTOs
├── domain/            # Models, use cases, repository interfaces
└── presentation/      # Screens, widgets, providers
```

## Deployment

Push to `main` → GitHub Actions builds Flutter Web → auto-deploys to GitHub Pages.

## Tech Stack

| Concern | Package |
|---|---|
| Navigation | `go_router` |
| State Management | `flutter_riverpod` |
| Local Storage | `shared_preferences` |
| Fonts | `google_fonts` + custom Inter |
| Linting | `flutter_lints` + `riverpod_lint` |
