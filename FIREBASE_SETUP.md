# Firebase Setup Guide

## Quick Start (For Team Members)

**After cloning the repo, run:**
```bash
./setup.sh
```

This will prompt you to get the `.env` file from a teammate.

---

## Sharing Secrets with Teammates

### Option 1: Password Manager (Recommended) 🔐
Share the `.env` file via:
- **1Password** - Create a shared vault
- **Bitwarden** - Use Send feature
- **LastPass** - Shared folder

### Option 2: Encrypted File
```bash
# Encrypt (sender)
gpg --symmetric --cipher-algo AES256 .env
# This creates .env.gpg - share this file

# Decrypt (receiver)  
gpg --decrypt .env.gpg > .env
```

### Option 3: Secure Direct Transfer
- Signal / WhatsApp (disappearing messages)
- Slack DM (then delete after)
- AirDrop / nearby share

---

## First-Time Firebase Setup

If you're setting up a **new Firebase project**:

### 1. Create Firebase Project
Go to [Firebase Console](https://console.firebase.google.com/) and create a project.

### 2. Enable Services
- **Authentication** → Google Sign-In, Anonymous
- **Cloud Firestore** → Create database

### 3. Generate Config
```bash
dart pub global activate flutterfire_cli
cd apps/driver && flutterfire configure
cd apps/student && flutterfire configure
```

### 4. Create .env File
Copy your credentials to `.env`:
```bash
cp .env.example .env
# Edit .env with values from firebase_options.dart
```

### 5. Share with Team
Use one of the sharing methods above to distribute `.env` to teammates.

---

## Files Overview

| File | Purpose | Git Status |
|------|---------|------------|
| `.env` | Your secrets | ❌ Ignored |
| `.env.example` | Template | ✅ Committed |
| `setup.sh` | Config generator | ✅ Committed |
| `firebase_options.dart` | Generated config | ❌ Ignored |
| `google-services.json` | Android config | ❌ Ignored |
