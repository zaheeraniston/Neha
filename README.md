<div align="center">
  <img src="https://raw.githubusercontent.com/zaheeraniston/Neha/main/assets/icon/neha_logo.png" alt="Neha Logo" width="110" />
  <h1>Neha — Personal Digital Wellbeing & Activity Logger</h1>
  <p><strong>A product by <a href="https://neuroxtechnology.com">Neurox Technology</a></strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.38+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Kotlin-Native%20Android-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white" alt="Kotlin" />
    <img src="https://img.shields.io/badge/Storage-100%25%20Local%20SQLite-0D9488?style=for-the-badge" alt="SQLite" />
    <img src="https://img.shields.io/badge/Export-Designer%20A4%20PDF-E11D48?style=for-the-badge" alt="PDF" />
  </p>
  <p>
    <a href="https://github.com/zaheeraniston/Neha/releases/latest/download/neha-app-release.apk">
      <img src="https://img.shields.io/badge/Download%20Neha%20APK-v1.1.0%20Android-EC4899?style=for-the-badge&logo=android&logoColor=white" alt="Download Neha APK" />
    </a>
    <a href="https://github.com/zaheeraniston/Neha/releases/latest/download/neha-viewer-release.apk">
      <img src="https://img.shields.io/badge/Download%20Neha%20Viewer%20APK-v1.1.0%20Android-8B5CF6?style=for-the-badge&logo=android&logoColor=white" alt="Download Neha Viewer APK" />
    </a>
  </p>
</div>

---

## Download Android Apps

- **Neha App (Primary Tracker):** [Download `neha-app-release.apk` (v1.1.0)](https://github.com/zaheeraniston/Neha/releases/latest/download/neha-app-release.apk)
- **Neha Viewer App (Companion Viewer):** [Download `neha-viewer-release.apk` (v1.1.0)](https://github.com/zaheeraniston/Neha/releases/latest/download/neha-viewer-release.apk)
- **All Releases:** [GitHub Releases](https://github.com/zaheeraniston/Neha/releases)

---

## Overview

**Neha** is an Android-first personal activity, screen-time, call-log, and message-history companion built with **Flutter** and **Native Android (Kotlin)**. It logs every app session, incoming notification, chat reply, and phone call locally on your device with exact dates and timestamps — and lets you export any day (or any specific app) as a **clean, executive-grade A4 PDF report**.

> **100% Local & Private:** All activity logs are stored permanently in an on-device SQLite database (`neha_logs.db`). Nothing is uploaded to external servers.

---

## Key Features

- **Screen Time & App Usage Analytics**: Reconstructs exact app open/close sessions, launch counts, and daily foreground durations via Android `UsageStatsManager` and real-time `AccessibilityService`.
- **Messages & Replies Logger**: Captures incoming messages and inline/in-app replies (`You -> Contact`) across WhatsApp, WhatsApp Business, Messenger, Instagram, Telegram, SMS, and Snapchat using `NotificationListenerService` (`MessagingStyle` + `InboxStyle`) and `AccessibilityService`.
- **Call Logs & Talk-Time Tracker**: Tracks Incoming, Outgoing, Missed, and Rejected calls with contact names, phone numbers, timestamps, and call durations.
- **Complete A-to-Z Chronological Timeline**: Unified, searchable, filterable timeline of every app switch, screen, tap, search input, message, reply, and call.
- **Permanent On-Device History**: Syncs system usage and call logs into local SQLite (`neha_logs.db`) so historical days are never lost even when Android rotates system logs.
- **1-Tap Designer PDF Export**: Generates multi-page A4 PDF reports with KPI summary cards, usage-share progress bars, call tables, message tables, deleted items, and the full timeline — with instant **Open PDF** support.
- **Neha Viewer Companion App ([`neha_viewer/`](neha_viewer/))**: Pair via **1-minute rotating 6-digit code** or **QR code** over local Wi-Fi/Hotspot. Stays connected persistently until disconnected from Neha Viewer.

---

## Architecture

```text
lib/
├── main.dart                     # Material 3 app entry & light/dark theme
├── models/
│   └── activity_models.dart      # Strongly-typed models & A-to-Z timeline builder
├── services/
│   ├── activity_service.dart     # MethodChannel bridge & demo preview generator
│   ├── pdf_report_service.dart   # Custom multi-page A4 PDF layout engine
│   └── pdf_saver_*.dart          # Platform-safe PDF saver (Android IO & Web)
└── screens/
    ├── home_screen.dart          # 5-tab UI (Home, Timeline, Messages, Calls, PDF)
    ├── pdf_export_tab.dart       # Live PDF preview, Save & Share
    └── permissions_sheet.dart    # Guided 6-step Android permission setup

android/app/src/main/kotlin/com/neha/app/neha/
├── MainActivity.kt               # MethodChannel & runtime permission handler
├── NehaDatabaseHelper.kt         # Permanent SQLite v3 storage (sessions, calls, messages, events)
├── NehaNotificationListener.kt   # 24/7 Notification & MessagingStyle reply collector
├── NehaAccessibilityService.kt   # In-app chat, sent reply & micro-event collector
├── UsageStatsHelper.kt           # Daily app usage & session reconstruction
├── CallLogHelper.kt              # Call log reader + permanent DB sync
└── NehaBootReceiver.kt           # Auto-rebind after device reboot or update
```

---

## Required Android Permissions

Neha uses standard, user-consented Android system APIs:
1. **Usage Access** (`PACKAGE_USAGE_STATS`) — App screen time & session durations.
2. **Notification Access** (`BIND_NOTIFICATION_LISTENER_SERVICE`) — Incoming notifications & inline replies.
3. **Accessibility Service** (`BIND_ACCESSIBILITY_SERVICE`) — In-app messages, sent replies & micro-events (password fields are always skipped).
4. **Call Logs & Contacts** (`READ_CALL_LOG`, `READ_CONTACTS`) — Call history & contact names.
5. **Unrestricted Battery Mode** (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`) — Prevents background killing after reboot.

---

## Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis & tests
flutter analyze
flutter test

# 3. Build Android Release APK
flutter build apk --release
```

The compiled APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

---

## Social Media & Brand Assets

Promotional posters for LinkedIn & Instagram are included in [`marketing/posters/`](marketing/posters/).

---

<div align="center">
  <img src="https://raw.githubusercontent.com/zaheeraniston/Neha/main/assets/icon/neurox_logo.png" alt="Neurox Technology" width="220" />
  <p>
    <strong>NEUROX TECHNOLOGY</strong><br />
    Website: <a href="https://neuroxtechnology.com">neuroxtechnology.com</a> •
    Email: <a href="mailto:zaheer@neuroxtechnology.com">zaheer@neuroxtechnology.com</a> •
    Phone: +91 8453031680<br />
    Instagram: <a href="https://instagram.com/neuroxtechnology">@neuroxtechnology</a> •
    Chapar, Assam, India
  </p>
</div>
