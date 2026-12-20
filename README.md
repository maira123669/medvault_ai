# 🚀 FLUTTER PROJECT

<div align="center">

# MEDVAULT AI

### Intelligent Health Management & AI-Powered Medical Assistant

**Your Health Information, Organized Intelligently.**

<p>
  <img src="https://img.shields.io/badge/Project-Flutter%20Application-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Language-Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/AI-Qwen%202.5-7B61FF?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Backend-FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white" />
  <img src="https://img.shields.io/badge/Database-Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" />
</p>

---

**A smarter approach to digital healthcare, medical information management, and AI-assisted health guidance.**

</div>

---

# 📖 01. Project Overview

**MedVault AI** is an intelligent Flutter-based health management application designed to bring personal health information, medical document management, and AI-assisted guidance together in one mobile platform.

The application integrates Artificial Intelligence, Optical Character Recognition (OCR), Firebase cloud services, and encrypted local data storage to help users organize and access their health information.

MedVault AI focuses on providing a convenient, organized, and accessible digital healthcare experience while supporting responsible, educational use of AI.

# ✨ 02. Core Features

## 🤖 2.1 AI Health Assistant
- AI-powered conversational health assistance.
- English, Urdu, and Roman Urdu support.
- Online and locally hosted AI inference approaches.
- Custom medical and general conversation dataset.
- Character-level TF-IDF retrieval.
- Qwen 2.5 1.5B language model.
- Persistent AI conversation history using Cloud Firestore.
- Ability to reopen previous conversations.

## 📄 2.2 Medical Report Management
- Medical document upload and organization.
- OCR-based text extraction from report images.
- Access to extracted medical information.
- Centralized personal medical record management.

## 💊 2.3 Medicine Scanner
- Capture or select medicine images.
- Extract visible text using OCR.
- Assist users in reading medicine-related information.

## 🩺 2.4 Injury Monitor
- Capture or select images for personal monitoring.
- Add notes and record health concerns.
- Encrypted local injury history.
- Compare previously saved images.
- Review and manage monitoring records.

## 🚨 2.5 Emergency Assistance
- Emergency information management.
- Emergency QR functionality.
- Emergency information sharing.
- Dedicated emergency information web page.
- Firebase Cloud Functions backend support.

## 🔐 2.6 Authentication & Profile Management
- Firebase Authentication.
- User registration and login.
- Personal profile management.
- User-specific cloud data organization.

## 📅 2.7 Appointments & Notifications
- Appointment management screens.
- Notification-related functionality.

## 🛡️ 2.8 Data Protection
- Encrypted local injury-monitoring records.
- Secure local key storage.
- Firebase security rules.
- User-specific cloud data access.

---

# 🧠 03. Artificial Intelligence Architecture

MedVault AI uses a **Retrieval-Assisted Language Model Architecture** to provide contextual responses.

### Language Model
**Qwen 2.5 1.5B**

The application uses Qwen as its conversational language model through a locally hosted AI backend.

### Custom Dataset

A custom dataset named `MedVaultAI_320_Final_Dataset` was prepared for medical and general conversational questions.

**Supported languages:**
- English
- Urdu Script
- Roman Urdu

### TF-IDF Retrieval Mechanism

A character-level TF-IDF retrieval system identifies relevant examples from the custom dataset.

**Processing workflow:**

1. User submits a question.
2. The retrieval system compares the question with dataset examples.
3. Relevant examples are selected using similarity matching.
4. Retrieved examples are supplied as contextual information.
5. Qwen generates a response using the provided context.

### Backend Integration

The Python FastAPI backend connects the Flutter application to the retrieval system and language model.

### Online & Offline Approaches

| Mode | Approach |
|---|---|
| Online | Uses the configured AI backend and model connection. |
| Offline | Uses locally hosted Qwen inference through Ollama. |

The local approach avoids dependency on an external cloud AI API, provided the local model and backend are running and reachable.

**Technical note:** This is a retrieval-assisted approach, not training Qwen from scratch or fine-tuning the model.

---

# 🏗️ 04. System Architecture

```text
                    MEDVAULT AI
                         |
                FLUTTER APPLICATION
                         |
       +-----------------+-----------------+
       |                 |                 |
   AI ASSISTANT      HEALTH RECORDS     USER PROFILE
       |                 |                 |
       |              OCR SERVICES     FIREBASE AUTH
       |                 |                 |
       +-----------------+-----------------+
                         |
                  BACKEND SERVICES
                         |
             +-----------+-----------+
             |                       |
          FASTAPI              FIREBASE SERVICES
             |                       |
       TF-IDF RETRIEVAL          FIRESTORE
             |                  STORAGE
         QWEN 2.5               FUNCTIONS
             |
           OLLAMA
```

---

# 🛠️ 05. Technology Stack

| Technology | Application |
|---|---|
| Flutter | Cross-platform mobile development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud database |
| Firebase Storage | Cloud file storage integration |
| Firebase Cloud Functions | Backend functionality |
| Firebase Hosting | Emergency information web page |
| Google ML Kit | OCR text recognition |
| Python | AI backend development |
| FastAPI | Backend API |
| Qwen 2.5 1.5B | Language model |
| Ollama | Local AI model execution |
| TF-IDF | Context retrieval |
| SQLite | Local database |
| AES-GCM | Data encryption |
| Flutter Secure Storage | Secure key storage |

---

# 📂 06. Project Structure

```text
medvault_ai/
│
├── android/
├── assets/
├── functions/
├── hosting/
│
├── lib/
│   ├── features/
│   │   ├── ai_assistant/
│   │   ├── appointments/
│   │   ├── auth/
│   │   ├── care_assist/
│   │   ├── dashboard/
│   │   ├── home/
│   │   ├── injury_scanner/
│   │   ├── medicine_scanner/
│   │   ├── navigation/
│   │   ├── notifications/
│   │   ├── offline/
│   │   ├── profile/
│   │   ├── reports/
│   │   ├── services/
│   │   ├── settings/
│   │   ├── share/
│   │   └── splash/
│   │
│   └── main.dart
│
├── test/
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

---

# ⚙️ 07. Installation & Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Git
- Firebase project configuration

For AI backend functionality:

- Python
- Ollama
- Qwen 2.5 1.5B model

### Step 1 — Clone Repository

```bash
git clone https://github.com/maira123669/medvault_ai.git
```

### Step 2 — Open Project Directory

```bash
cd medvault_ai
```

### Step 3 — Install Dependencies

```bash
flutter pub get
```

### Step 4 — Configure Firebase

Configure Firebase using FlutterFire and provide the appropriate Android Firebase configuration.

Enable the Firebase services required by the application's deployed features.

### Step 5 — Run Application

```bash
flutter run
```

---

# 🧩 08. AI Backend Configuration

### Install / Run Ollama

Install Ollama on the computer hosting the local AI model.

### Download Qwen

```bash
ollama pull qwen2.5:1.5b
```

### Start FastAPI Backend

From the backend directory, install the project's Python requirements and run the configured FastAPI application.

Example command:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

**Note:** The actual backend entry-point and network address must match the project's configuration.

---

# 📱 09. Android Build Instructions

### Debug Build

```bash
flutter build apk --debug
```

### Production Release Build

```bash
flutter build apk --release
```

### Architecture-Specific APKs

```bash
flutter build apk --release --split-per-abi
```

**Generated APK directory:**

```text
build/app/outputs/flutter-apk/
```

---

# 🔒 10. Privacy & Medical Safety

MedVault AI is intended to support personal health-information management and educational health assistance.

- Authentication and access controls help protect user-specific information.
- Local injury-monitoring records use encryption.
- Cloud data protection depends on Firebase security configuration.
- AI-generated responses may contain inaccuracies.
- The application does not replace professional medical diagnosis or treatment.
- Medical decisions should be made with qualified healthcare professionals.

---

# 🚧 11. Development Status

**Project Status:** Active Development

The project brings together:

- Flutter mobile application development.
- AI-assisted conversational functionality.
- Firebase cloud integration.
- Medical OCR services.
- Encrypted local data management.
- Emergency assistance features.
- Application testing and performance optimization.

Further testing and refinement are ongoing.

---

# 🔮 12. Future Enhancements

- Improved AI response evaluation.
- Enhanced medical document understanding.
- Expanded offline deployment support.
- Health-data visualization and trends.
- Advanced privacy and security testing.
- APK size and application performance optimization.
- Improved accessibility and user experience.

---

# 👩‍💻 13. Developer Information

| Detail | Information |
|---|---|
| Project Name | MedVault AI |
| Developer | Maira Masood |
| Degree | BS Computer Science |
| Semester | 5th Semester |
| Institution | KICSIT Kahuta |
| Project Type | Mobile Application Development |
| Development Framework | Flutter & Dart |

---

# 🙏 14. Acknowledgement

MedVault AI represents an academic development effort to integrate mobile technologies, artificial intelligence, and digital health management into a unified application.

The project aims to make personal health information more accessible, organized, and understandable through modern software technologies.

---

<div align="center">

# 💚 MEDVAULT AI

### Your Health Information, Organized Intelligently.

**Designed & Developed with Flutter**

</div>
