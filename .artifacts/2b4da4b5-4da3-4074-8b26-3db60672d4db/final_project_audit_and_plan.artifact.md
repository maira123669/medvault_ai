# MedVault AI — Final Read-Only Project Audit & Enhancement Master Report

## 1. Existing Feature Inventory and Implementation Status
- **Firebase Auth (Email/Password & Google Sign-In)**: Verified functional (`AuthService`, `LoginScreen`, `SignupScreen`, `MedVaultAuthGate`).
- **Health Summary Dashboard (`HomeScreen`)**: Verified functional. Apple Health inspired layout, summary stats, quick actions, and Medical ID card.
- **Medical Vault & Reports (`ReportsScreen`, `UploadScreen`, `ReportViewerScreen`, `ReportService`)**: Verified functional. Local + Cloud Storage backup, Firestore tracking, category filters, search, and ML Kit OCR.
- **AI Health Assistant (`AIAssistantScreen`, `AIService`, `MedVaultV55Engine`)**: Verified functional. Chat interface, OCR report context, local TF-IDF reasoning engine, and FastAPI backend fallback.
- **Healthcare Services (`HealthServicesScreen`)**: Verified functional.
  - **Nearby Hospitals**: Geolocator + OpenStreetMap Overpass API + Kahuta/Rawalpindi regional fallbacks + Google Maps directions & phone calling.
  - **Home Nursing Care**: Care request form & Firestore request history.
  - **Medicine Reminders**: Daily scheduled local notifications (`flutter_local_notifications` & `timezone`) with CRUD persistence.
  - **Emergency Rescue**: Direct 1122 emergency dialer.
- **Appointments (`AppointmentsScreen`, `AddAppointmentScreen`, `AppointmentService`)**: Verified functional. Doctor visit management and booking with Firestore persistence.
- **Share Health Records (`ShareScreen`)**: Verified functional. Document selection and multi-file sharing (`share_plus`).
- **Health Passport & Profile (`ProfileScreen`)**: Verified functional. Profile completion gauge, editable personal & medical information, emergency contact, and secure logout.

## 2. Current Flutter Architecture and Important Files
- **Framework**: Flutter 3 / Dart (Material 3, Apple Health design system, Teal primary `#10988B`).
- **Important Files**:
  - `lib/main.dart`: Entry point and auth state gate (`MedVaultAuthGate`).
  - `lib/core/theme/app_theme.dart`: ThemeData with custom page transitions and component themes.
  - `lib/core/constants/app_colors.dart`: Centralized color palette tokens.
  - `lib/core/services/ai_service.dart`: AI logic client.
  - `lib/core/services/report_service.dart`: Vault and storage service.
  - `lib/core/services/hospital_finder_service.dart`: OpenStreetMap Overpass API and Geolocator service.
  - `lib/core/services/notification_service.dart`: Local notifications service.
  - `lib/features/home/home_screen.dart`: Dashboard screen.
  - `lib/features/ai_assistant/ai_assistant_screen.dart`: AI chatbot screen.
  - `lib/features/reports/reports_screen.dart`: Vault screen.
  - `lib/features/services/health_services_screen.dart`: Healthcare services tab screen.

## 3. Firebase Authentication, Firestore, and Storage Structure
- **Authentication**: `FirebaseAuth` instance with email/password and Google Sign-In.
- **Firestore Collections**:
  - `/users/{uid}`: Profile information.
  - `/users/{uid}/reports/{reportId}`: Report metadata.
  - `/users/{uid}/appointments/{appointmentId}`: Consultation records.
  - `/users/{uid}/medicines/{medicineId}`: Medicine reminders.
  - `/users/{uid}/nursing_requests/{requestId}`: Nursing care requests.
  - `/users/{uid}/ai_chats/{chatId}/messages/{msgId}`: Cloud-synced chat history (Proposed).
- **Storage**: `/users/{uid}/reports/{fileName}`.

## 4. FastAPI, Ollama, Qwen Model, TF-IDF, and Dataset Details
- **FastAPI Backend**: Runs locally on developer laptop (`http://192.168.1.2:8000/chat`).
- **Ollama Model**: `qwen2.5:1.5b`.
- **TF-IDF Retrieval**: Character n-gram TF-IDF matching in `MedVaultV55Engine`.
- **Dataset**: `assets/ai/medvault_v55.json` (1.3 MB, 320+ questions, English/Urdu/Roman Urdu support).

## 5. Proposed Online AI Integration and Offline Architecture
- **Online AI**: Secure cloud API route via FastAPI backend (`http://192.168.1.2:8000/chat`).
- **Offline AI**: Local Ollama Qwen 2.5 1.5B via laptop backend, with standalone TF-IDF engine fallback (`MedVaultV55Engine`) when backend is unreachable.

## 6. Automatic Fallback and Manual Mode Behavior
- **Automatic Mode**: Automatically tests cloud availability. If online, uses Qwen cloud model. If unreachable, fails over to local offline engine.
- **Manual Online Mode**: Forces online routing; shows error if offline (no silent fallback).
- **Manual Offline Mode**: Forces local engine without outbound API calls.

## 7. Exact Files to Be Modified, with Planned Changes
1. `lib/core/services/ai_service.dart`: Add explicit mode routing (`automatic`, `online`, `offline`) and timeout handling.
2. `lib/features/ai_assistant/ai_assistant_screen.dart`: Redesign into ChatGPT/Gemini inspired UI with sidebar history drawer, mode selector, markdown rendering, and Firestore chat sync.

## 8. Risks to Existing Functionality and Firebase Data
- **Risk**: Potential network timeout or Firestore write rule conflict.
- **Mitigation**: Strict adherence to existing user data paths (`users/{uid}`), comprehensive timeout handling (25s), and fallback to local TF-IDF engine. Zero existing data schemas will be altered.

## 9. Complete Testing and Verification Plan
- Covers all 11 test categories: Auth lifecycle, Dashboard/Vault/OCR/Appointments/Health Services, Firebase persistence after logout/login, Online AI multi-turn, Offline TF-IDF/Ollama, Automatic fallback, Multilingual handling (English/Urdu/Roman Urdu), API timeout/error resilience, Firebase user data isolation, Android performance/launch, and regression testing.

## 10. Backup and Rollback Strategy
- Existing file backups (`ai_service.dart.backup`) and git version control provide instant rollback if needed.

## 11. Performance Improvements and Expected Limitations
- **Improvements**: First-token responsiveness, seamless online-to-offline failover, and cloud chat history persistence.
- **Limitations**: Local Ollama execution requires the developer laptop to be on the same Wi-Fi network (`192.168.1.2`).
