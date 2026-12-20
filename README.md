# medvault_ai

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
writing{variant="document" id="82641"}
# MedVault AI
### Intelligent Health Management & AI-Powered Medical Assistant

<p align="center">
  <strong>A smarter way to organize, understand, and manage personal health information.</strong>
</p>

---

## Overview

**MedVault AI** is a Flutter-based intelligent health management application designed to help users organize medical information, manage health records, and access AI-assisted health guidance through a unified mobile platform.

The application combines artificial intelligence, optical character recognition (OCR), cloud-based data management, and local storage to provide convenient access to personal health information.

MedVault AI aims to make health information easier to manage, understand, and access while supporting responsible use of AI for educational medical assistance.

## Key Features

### 1. AI Health Assistant
- AI-powered conversational health assistance.
- Support for English, Urdu, and Roman Urdu.
- Online and locally hosted AI inference approaches.
- Context retrieval using a custom dataset and TF-IDF similarity matching.
- Access to previous conversations through persistent chat history.
- Firebase Cloud Firestore integration for authenticated users.

### 2. Medical Report Management
- Upload and organize medical documents.
- Extract text from medical report images using OCR.
- Support for understanding extracted medical information.
- Centralized organization of personal health records.

### 3. Medicine Scanner
- Capture or select medicine images.
- Extract visible text using OCR.
- Assist users in reading medicine-related information.

### 4. Injury Monitor
- Capture or select images for personal injury monitoring.
- Add notes and information about recorded concerns.
- Maintain encrypted local injury history.
- Compare previously saved images.
- Review and manage saved monitoring records.

### 5. Emergency Assistance
- Emergency information management.
- Emergency QR functionality.
- Emergency information sharing features.
- Dedicated emergency web page and backend support.

### 6. User Authentication & Profile
- Firebase Authentication integration.
- User registration and login.
- Personal profile management.
- User-specific data organization.

### 7. Appointments & Notifications
- Appointment management screens.
- Notification-related application functionality.

### 8. Local Data Protection
- Encrypted local injury-monitoring records.
- Secure local storage mechanisms.
- Firebase security rules for cloud data access.

---

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud database |
| Firebase Storage | Cloud file storage integration |
| Firebase Cloud Functions | Backend functionality |
| Firebase Hosting | Emergency information web page |
| Google ML Kit | Optical Character Recognition |
| Python | AI backend development |
| FastAPI | AI backend API |
| Qwen 2.5 1.5B | Local language model |
| Ollama | Local model execution |
| TF-IDF | Dataset-based retrieval |
| SQLite | Local injury-monitoring database |
| AES-GCM | Local record encryption |
| Flutter Secure Storage | Secure key storage |

---

## AI Architecture

MedVault AI uses a retrieval-assisted language model architecture.

### Language Model

The application uses **Qwen 2.5 1.5B** as its language model.

### Custom Dataset

A custom dataset named `MedVaultAI_320_Final_Dataset` was prepared to provide relevant examples for medical and general conversational questions.

The dataset includes:
- English
- Urdu script
- Roman Urdu

### TF-IDF Retrieval

A character-level TF-IDF retrieval mechanism is used to identify relevant examples from the custom dataset.

The retrieval process:
1. Receives the user's question.
2. Compares it with available dataset examples.
3. Retrieves relevant examples using similarity matching.
4. Provides the retrieved context to Qwen.
5. Generates a response using the language model.

### Backend Communication

The Python FastAPI backend connects the Flutter application with the AI model and retrieval system.

### Online and Offline Approaches

**Online mode:** Uses the configured AI backend and model connection.

**Offline mode:** Uses local inference through Ollama rather than relying on an external cloud AI API.

Local backend availability and device connectivity requirements depend on the deployment configuration.

**Important:** The project uses retrieval-augmented context. It does not claim that Qwen was trained from scratch or fine-tuned using the custom dataset.

---

## Application Architecture

```text
                 MEDVAULT AI
                      |
              Flutter Application
                      |
        +-------------+-------------+
        |             |             |
    AI Assistant   Health Records  User Profile
        |             |             |
        |          OCR Services   Firebase Auth
        |             |             |
        +-------------+-------------+
                      |
                Backend Services
                      |
          +-----------+-----------+
          |                       |
       FastAPI              Firebase Services
          |                       |
      TF-IDF Retrieval       Cloud Firestore
          |                  Firebase Storage
      Qwen 2.5               Cloud Functions
          |
        Ollama
```

---

## Project Structure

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

## Installation and Setup

### Prerequisites

Install the following development tools:

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Git
- Firebase project configuration

For the local AI backend:

- Python
- Ollama
- Qwen 2.5 1.5B model

### 1. Clone the Repository

```bash
git clone https://github.com/maira123669/medvault_ai.git
```

### 2. Navigate to the Project

```bash
cd medvault_ai
```

### 3. Install Flutter Dependencies

```bash
flutter pub get
```

### 4. Configure Firebase

Configure your Firebase project using FlutterFire and ensure the appropriate Android Firebase configuration is available.

Required Firebase services depend on the features enabled in your deployment.

### 5. Run the Application

```bash
flutter run
```

---

## AI Backend Setup

The AI backend is maintained separately from the Flutter application.

### 1. Install Ollama

Install Ollama on the machine hosting the local AI model.

### 2. Download the Model

```bash
ollama pull qwen2.5:1.5b
```

### 3. Start the FastAPI Backend

Navigate to the backend directory, install its Python dependencies, and start the FastAPI application according to its configuration.

Example:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

The Flutter application must be configured to use the correct reachable backend address.

---

## Build for Android

### Debug APK

```bash
flutter build apk --debug
```

### Release APK

```bash
flutter build apk --release
```

### Split APKs by Architecture

```bash
flutter build apk --release --split-per-abi
```

Generated APK files are available in:

```text
build/app/outputs/flutter-apk/
```

---

## Privacy and Medical Safety

MedVault AI is designed to support health-information organization and educational assistance.

- Personal records should be protected through appropriate authentication and access controls.
- Local injury-monitoring records use encryption.
- Cloud security depends on correctly configured Firebase rules and permissions.
- AI-generated responses are informational and may contain errors.
- The application is not a replacement for qualified medical professionals.
- Users should consult healthcare professionals for diagnosis, prescriptions, and treatment decisions.

---

## Development Status

MedVault AI is an actively developed academic software project.

Its development includes:
- Flutter mobile application development.
- Firebase integration.
- AI backend implementation.
- Medical OCR integration.
- Local encrypted data management.
- Emergency assistance functionality.
- Application testing and optimization.

Some features and deployment configurations may require further testing and refinement.

---

## Future Enhancements

- Improved AI response evaluation.
- More comprehensive medical document analysis.
- Improved offline deployment on supported devices.
- Enhanced data visualization and health trends.
- Expanded security and privacy testing.
- Performance and APK-size optimization.
- Improved accessibility and user experience.

---

## Developer

**Project:** MedVault AI  
**Developer:** Maira Masood  
**Degree:** BS Computer Science  
**Semester:** 5th Semester  
**Institution:** KICSIT Kahuta  
**Project Category:** Mobile Application Development  

---

## Acknowledgement

This project represents an effort to combine mobile application development, artificial intelligence, and digital health management into one integrated platform.

Developed with the goal of making personal health information more accessible, organized, and understandable.

---

<p align="center">
  <strong>MedVault AI — Your Health Information, Organized Intelligently.</strong>
</p>
