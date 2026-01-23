# System Prerequisites & Setup Guide

This document lists the tools and packages required to build and run the CampusEV applications for **Windows** and **Linux (Ubuntu)**.

---

# Windows Setup (Using Android Studio)

## 1. Install Android Studio

1. Download **Android Studio** from [https://developer.android.com/studio](https://developer.android.com/studio)
2. Run the installer and follow the setup wizard
3. During installation, ensure these components are selected:
   - Android SDK
   - Android SDK Platform
   - Android Virtual Device
   - Android SDK Build-Tools
   - Android SDK Command-line Tools

## 2. Install Flutter SDK

1. Download Flutter SDK from [https://flutter.dev/docs/get-started/install/windows](https://flutter.dev/docs/get-started/install/windows)
2. Extract the zip file to a desired location (e.g., `C:\src\flutter`)
3. Add Flutter to your PATH:
   - Search for "Environment Variables" in Windows
   - Click "Environment Variables"
   - Under "User variables", select "Path" and click "Edit"
   - Click "New" and add the path to `flutter\bin` (e.g., `C:\src\flutter\bin`)
4. Verify installation:
   ```powershell
   flutter doctor
   ```

## 3. Configure Android SDK in Android Studio

1. Open **Android Studio** → **More Actions** → **SDK Manager**
2. In **SDK Platforms** tab, install:
   - Android API 36 (latest)
   - Android API 34 (for Cloud Firestore)
   - Android API 33 (for Firebase Auth)
3. In **SDK Tools** tab, install:
   - Android SDK Build-Tools 35.0.0
   - Android SDK Command-line Tools
   - CMake 3.22.1
   - NDK (Side by side) 28.2.13676358 or latest
   - Google Play services
4. Note your Android SDK Location (e.g., `C:\Users\[YourName]\AppData\Local\Android\Sdk`)

## 4. Accept Android Licenses

Open PowerShell or Command Prompt and run:

```powershell
flutter doctor --android-licenses
```

Accept all licenses by typing `y` when prompted.

## 5. Install Git

1. Download Git from [https://git-scm.com/download/win](https://git-scm.com/download/win)
2. Run the installer with default settings
3. Verify installation:
   ```powershell
   git --version
   ```

## 6. Firebase Setup for Windows

1. **Install Node.js** (if not already installed):
   - Download from [https://nodejs.org/](https://nodejs.org/)
   - Install with default settings
2. **Install Firebase CLI**:
   ```powershell
   npm install -g firebase-tools
   ```
3. **Install FlutterFire CLI**:
   ```powershell
   dart pub global activate flutterfire_cli
   ```
4. **Get SHA-1 for Google Sign-In**:
   ```powershell
   keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
   ```

   - Copy the SHA-1 fingerprint
   - Add it to Firebase Console → Project Settings → Your Apps → Android app

## 7. Verify Setup

Run Flutter Doctor to ensure everything is configured:

```powershell
flutter doctor -v
```

All items should show green checkmarks ✓.

---

# Linux Setup (Ubuntu)

## 1. Core Development Tools

- **Flutter SDK**: Channel stable (v3.x or later).
- **Git**: For version control.
- **ADB (Android Debug Bridge)**: `sudo apt install adb`

## 2. Java Development Kit (JDK)

The Android build system (Gradle 8+) requires **OpenJDK 17 or 21**.
We successfully used **OpenJDK 21**.

```bash
sudo apt install openjdk-21-jdk
```

_After installation, you may need to set:_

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

- **Android API 36** (latest supported)
- **Android API 34** (Cloud Firestore dependency)
- **Android API 33** (Firebase Auth dependency)
- **Build Tools 35.0.0**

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

- **CMake 3.22.1**:
  ```bash
  yes | sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager "cmake;3.22.1"
  ```
- **Android NDK (Side-by-side) 28.2.x**:
  ```bash
  yes | sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager "ndk;28.2.13676358"
  ```

## 5. Linux Dependencies (Optional)

If running on Linux Desktop:

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev
```

## 6. Firebase Setup

- **Firebase CLI**: `npm install -g firebase-tools`
- **FlutterFire CLI**: `dart pub global activate flutterfire_cli`
- **Google Sign-In**:
  - Get SHA-1: `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
  - Add SHA-1 to Firebase Console > Project Settings.

