# MedVault AI — Comprehensive Clarification & Technical Architecture Report

## 1. Laptop-Hosted Ollama / FastAPI Backend Reachability
- **Clarification**: The Ollama Qwen model (`qwen2.5:1.5b`) and FastAPI backend run locally on the developer's laptop (`http://192.168.1.2:8000/chat`).
- **Network Behavior**: The Android phone reaches this backend via **local Wi-Fi LAN** when both the phone and laptop are connected to the same router.
- **Strict Distinction**: **Laptop-hosted Ollama is NOT standalone phone offline AI**. If the phone is disconnected from local Wi-Fi or the laptop is turned off, the phone cannot reach the FastAPI/Ollama backend. In that event, the app falls back to its on-device standalone TF-IDF engine (`MedVaultV55Engine`), which runs completely locally inside the Android APK using `assets/ai/medvault_v55.json` without requiring any network or server connection.

---

## 2. Distinction Between the Three AI Engines & Modes
1. **Online AI Mode (`AiMode.online`)**:
   - Routes requests exclusively to the FastAPI backend (`http://192.168.1.2:8000/chat`), which runs the laptop-hosted Ollama Qwen 2.5 1.5B model. Requires local Wi-Fi LAN connection to the developer laptop.
2. **Offline AI Mode (`AiMode.offline`)**:
   - Handled entirely on-device by `MedVaultV55Engine` using character n-gram TF-IDF retrieval against the bundled `medvault_v55.json` knowledge base. Requires zero network connection or server.
3. **Automatic AI Mode (`AiMode.automatic`)**:
   - First attempts Online AI via the laptop FastAPI backend. If unreachable, times out (after 25s), or throws a network/socket exception, it automatically fails over to the on-device TF-IDF engine.

---

## 3. Firestore Path Inspection (`users/{uid}/ai_chats`)
- **Inspection Result**: The Firestore subcollection path `users/{uid}/ai_chats` **does not currently exist** in the existing codebase. Past chat history in `AIAssistantScreen` currently relies solely on local `SharedPreferences`.
- **Compliance Rule**: Per your strict instructions (*"Do not change or create Firebase collections or security rules without my separate approval"*), **we will NOT create or use new Firestore collections for chat history**. Chat history will continue to use local persistence (`SharedPreferences`) or in-memory state as already implemented and verified, avoiding any unauthorized Firestore schema changes.

---

## 4. Git Status, Backup Files, and Rollback Procedure
- **Git Status**: Git is fully initialized (`git status` shows master branch with local working tree).
- **Existing Backups**: Multiple backup files exist in the workspace (`ai_service.dart.backup`, `lib/core/services/ai_service.dart.before_result_matching.bak`, etc.).
- **Full-Project Backup & Rollback Procedure**:
  - *Backup Step*: Before making any changes, create a git commit or branch snapshot: `git checkout -b backup-snapshot-pre-enhancement`.
  - *Rollback Step*: If any regression occurs, instantly revert via `git checkout master` or `git reset --hard HEAD`.

---

## 5. Preservation of All Existing Features
- **Screens & Navigation**: `HomeScreen`, `ReportsScreen`, `UploadScreen`, `AIAssistantScreen`, `AppointmentsScreen`, `HealthServicesScreen`, `ProfileScreen`, `ShareScreen`, and `SplashScreen` remain 100% untouched and preserved.
- **Firebase Collections & Auth**: Existing Firestore paths (`users/{uid}`, `reports`, `appointments`, `medicines`, `nursing_requests`) and `FirebaseAuth` / `MedVaultAuthGate` remain 100% untouched.
- **Vault, OCR & Services**: `ReportService`, `OcrService`, `HospitalFinderService`, `NursingService`, and `NotificationService` remain 100% untouched.

---

## 6. Exact AI Service Method Signatures & Backward Compatibility
- **Current Signature**:
  ```dart
  Future<String> askAI(String userPrompt, {String? reportContext})
  ```
- **Proposed Signature (Fully Backward Compatible)**:
  ```dart
  Future<String> askAI(
    String userPrompt, {
    String? reportContext,
    AiMode mode = AiMode.automatic,
  })
  ```
- **Compatibility Guarantee**: Because `mode` is an optional parameter with a default value (`AiMode.automatic`), any existing screen or widget calling `AIService().askAI(prompt, reportContext: context)` will compile and run with zero modifications or breaking changes.
