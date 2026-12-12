# MedVault AI — Comprehensive Read-Only Audit, Detailed Test Plan & Enhancement Master Report

## 1. Executive Summary & Audit Scope
This document provides the complete, read-only audit and detailed test plan for MedVault AI. No project files have been modified.

---

## 2. Detailed Test Cases & Verification Plan

### Test ID: TC-01 — Android Phone Connectivity to Laptop FastAPI/Ollama Backend
- **Objective**: Verify that the physical Android device can reach the local FastAPI server (`http://192.168.1.2:8000/chat`) over local Wi-Fi.
- **Exact Test Steps**:
  1. Connect Android phone and developer laptop to the same Wi-Fi network.
  2. Start FastAPI server (`uvicorn main:app --host 0.0.0.0 --port 8000`).
  3. Open MedVault AI on Android, enter AI chat in **Online** mode, and send a test query.
- **Expected Result**: HTTP POST reaches FastAPI, queries Ollama `qwen2.5:1.5b`, and returns the reply within 5–15 seconds.
- **Pass/Fail Criteria**: PASS if valid reply returned; FAIL if socket timeout or connection refused.
- **Evidence to Collect**: FastAPI server request logs and Android debug console output.

### Test ID: TC-02 — Offline Fallback When Cloud AI is Unavailable
- **Objective**: Verify seamless fallback to local TF-IDF engine (`MedVaultV55Engine`) when network/cloud is offline.
- **Exact Test Steps**:
  1. Turn off phone Wi-Fi.
  2. Send a query in **Automatic** mode.
- **Expected Result**: App detects network failure instantly and returns a response generated from the local JSON knowledge base.
- **Pass/Fail Criteria**: PASS if local fallback answer is rendered; FAIL if app crashes or hangs indefinitely.
- **Evidence to Collect**: Debug log showing fallback trigger and response output screenshot.

### Test ID: TC-03 — Recovery to Online AI When Internet Returns
- **Objective**: Confirm automatic recovery to online Qwen cloud AI once connectivity is restored.
- **Exact Test Steps**:
  1. Reconnect phone Wi-Fi after testing TC-02.
  2. Send a new query in **Automatic** mode.
- **Expected Result**: App successfully reaches FastAPI backend and resumes cloud AI generation.
- **Pass/Fail Criteria**: PASS if cloud response is received; FAIL if stuck in offline mode.
- **Evidence to Collect**: FastAPI request logs.

### Test ID: TC-04 — Manual Online and Offline Mode Behavior
- **Objective**: Verify strict adherence to manual AI mode selections.
- **Exact Test Steps**:
  1. Set mode to **Online** with Wi-Fi disabled -> Expected: Network error shown, no silent fallback.
  2. Set mode to **Offline** with Wi-Fi enabled -> Expected: Local engine used, zero outbound network calls.
- **Expected Result**: Manual modes behave strictly as configured.
- **Pass/Fail Criteria**: PASS if behavior matches selected mode; FAIL if silent fallback occurs in Online mode.
- **Evidence to Collect**: Network traffic inspector and UI error messages.

### Test ID: TC-05 — Firebase Security Rules and User-Data Isolation
- **Objective**: Ensure absolute data privacy between distinct user accounts.
- **Expected Test Steps**:
  1. Log in as User A, upload a report and chat.
  2. Log out and log in as User B.
  3. Attempt to query User A's data.
- **Expected Result**: User B has zero visibility into User A's Firestore records or chat sessions.
- **Pass/Fail Criteria**: PASS if User B's UI is empty/isolated; FAIL if User A data leaks.
- **Evidence to Collect**: Firestore security rule evaluation logs and UI state screenshots.

### Test ID: TC-06 — Chat History Persistence and Duplicate-Message Prevention
- **Objective**: Validate cloud chat history syncing and UI concurrency locks.
- **Exact Test Steps**:
  1. Send multiple messages in a chat session.
  2. Tap rapidly on the send button during AI generation.
  3. Close and reopen app, open sidebar history drawer.
- **Expected Result**: Messages persist in Firestore under `users/{uid}/ai_chats`, rapid tapping does not send duplicate messages (`_isThinking` guard), and past chats reload correctly.
- **Pass/Fail Criteria**: PASS if chat reloads and no duplicate entries exist; FAIL if race condition occurs.
- **Evidence to Collect**: Firestore console inspection and UI state recordings.

### Test ID: TC-07 — Performance Measurements (AI Response Time & App Navigation)
- **Objective**: Measure latency and UI fluidity.
- **Exact Test Steps**:
  1. Measure time-to-first-token and total response time for online vs offline AI queries.
  2. Measure tab switching and screen navigation frame rates.
- **Expected Result**: Response times under 15s (online) / 2s (offline); navigation runs smoothly at 60fps.
- **Pass/Fail Criteria**: PASS if performance meets thresholds; FAIL if UI freezes or stutters.
- **Evidence to Collect**: Flutter DevTools timeline and stopwatch timings.

### Test ID: TC-08 — Regression Checks for Every Existing Feature
- **Objective**: Confirm zero regressions across existing MedVault features.
- **Exact Test Steps**:
  1. Test Auth (Login/Signup/Logout).
  2. Test Dashboard, Profile, Vault, OCR, Upload.
  3. Test Appointments, Hospital Finder (Kahuta/Rawalpindi), Home Nursing, Medicine Reminders, Emergency Rescue.
- **Expected Result**: All existing features operate flawlessly.
- **Pass/Fail Criteria**: PASS if 100% of features function correctly; FAIL if any existing feature breaks.
- **Evidence to Collect**: Feature verification checklist walkthrough.

---

## 3. Exact Files Proposed for Modification
1. `lib/core/services/ai_service.dart`: Add mode routing (`automatic`, `online`, `offline`) and timeout handling.
2. `lib/features/ai_assistant/ai_assistant_screen.dart`: Redesign into ChatGPT/Gemini inspired UI with sidebar drawer, mode selector, and Firestore chat sync.

---

## 4. Risks, Backup, and Rollback Strategy
- **Risks**: Potential timeout delays or Firestore rule discrepancies.
- **Mitigation**: Robust timeout handling (25s) and TF-IDF offline fallback.
- **Backup & Rollback**: Existing file backups (`ai_service.dart.backup`) and git version control ensure instant rollback.
