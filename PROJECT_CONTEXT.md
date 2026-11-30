# Project Context & File Map

This document serves as a reference map of key directories and files in `lib/` to avoid unnecessary re-scanning.

## Directory Structure

### `lib/controllers/`
- `accessibility_controller.dart`: Manages accessibility settings, themes, TTS, and disability-specific modes.
- `account_controller.dart`: Manages user account data and profile updates.
- `auth_controller.dart`: Handles authentication flows (login, registration, logout, session management).
- `map_controller.dart`: Manages campus map state, navigation routes, and accessible points of interest.
- `profile_controller.dart`: Handles student/user disability profile setup and data synchronization.
- `registration_controller.dart`: Manages step-by-step registration and user onboarding state.
- `uld_controller.dart`: Manages ULD dashboard state, statistics, report queries, companion data, and student profile lookup.

### `lib/models/`
- `campus_map.dart`: Data models for campus locations, accessible routes, and map markers.
- `campus_report.dart`: Model for campus accessible facility reports and overdue status.
- `companion_request.dart`: Model for buddy system assistance requests.
- `disability_profile.dart`: Model for disability categories (Netra, Fisik, Pendamping) and tailored preferences.
- `session_token.dart`: Model for authentication sessions and token management.
- `user_account.dart`: Model representing user profile data (student ID, email, role, accessibility profile).

### `lib/services_external/`
- `database_kampus_service.dart`: Firestore / Database service for campus data, user profiles, and accessibility locations.
- `maps_service.dart`: External service handler for campus mapping data and spatial navigation.

### `lib/pages/`
- **`pages/auth/`**
  - `login_page.dart`: User login screen with accessibility support.
  - `onboarding_page.dart`: Onboarding flow introducing Difa+ features.
  - `register_page.dart`: Account registration screen.
  - `welcome_page.dart`: Welcome screen / landing screen before login/onboarding.
- **`pages/navigation/`**
  - `campus_map_page.dart`: Main interactive campus map interface for accessible navigation.
- **`pages/profile/`**
  - `complete_profile_page.dart`: Form screen for completing student/disability profile details.
  - `home_page.dart`: Main user dashboard with accessibility features and quick actions.
  - `profile_page.dart`: User profile view and accessibility preferences management.
- **`pages/uld/`**
  - `uld_dashboard_page.dart`: Main ULD dashboard container with tab navigation.
  - `uld_overview_tab.dart`: Overview metrics and disability category statistics.
  - `uld_reports_tab.dart`: Facility report management tab with status filters.
  - `uld_companions_tab.dart`: Active companions and companion requests tab.
  - `uld_users_tab.dart`: Student directory and disability profile viewer tab.

