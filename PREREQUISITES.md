# System Prerequisites & Setup Guide

This document lists the tools and packages required to build and run the CampusEV applications, specifically for **Linux (Ubuntu)** and **Android**.

## 1. Core Development Tools
*   **Flutter SDK**: Channel stable (v3.x or later).
*   **Git**: For version control.
*   **ADB (Android Debug Bridge)**: `sudo apt install adb`

## 2. Java Development Kit (JDK)
The Android build system (Gradle 8+) requires **OpenJDK 17 or 21**.
We successfully used **OpenJDK 21**.

```bash
sudo apt install openjdk-21-jdk
```
*After installation, you may need to set:*
```bash
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
```

## 3. Android SDK & Tools
The following components must be installed in your Android SDK (typically `/usr/lib/android-sdk` or `$HOME/Android/Sdk`).

**Command Line Tools (sdkmanager):**
Required to accept licenses and install dependencies.
```bash
sudo apt install google-android-cmdline-tools-13.0-installer
```

**Specific SDK Platforms & Build Tools:**
The project dependencies require these specific versions:
*   **Android API 36** (latest supported)
*   **Android API 34** (Cloud Firestore dependency)
*   **Android API 33** (Firebase Auth dependency)
*   **Build Tools 35.0.0**

**Manual Installation Command:**
```bash
yes | sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager \
    "platforms;android-36" \
    "platforms;android-34" \
    "platforms;android-33" \
    "build-tools;35.0.0"
```

**License Acceptance:**
You must accept the Google licenses:
```bash
yes | flutter doctor --android-licenses
# OR specific NDK/SDK license if that fails
yes | sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager --licenses
```

## 4. Native Development (NDK & CMake)
Required for building certain FlutterFire plugins on Android.

*   **CMake 3.22.1**:
    ```bash
    yes | sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager "cmake;3.22.1"
    ```
*   **Android NDK (Side-by-side) 28.2.x**:
    ```bash
    yes | sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager "ndk;28.2.13676358"
    ```

## 5. Linux Dependencies (Optional)
If running on Linux Desktop:
```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev
```

## 6. Firebase Setup
*   **Firebase CLI**: `npm install -g firebase-tools`
*   **FlutterFire CLI**: `dart pub global activate flutterfire_cli`
*   **Google Sign-In**:
    *   Get SHA-1: `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
    *   Add SHA-1 to Firebase Console > Project Settings.
