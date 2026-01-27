#!/bin/bash
set -e

echo "🚀 Starting Deployment Preparation..."

# 1. Create Deployment Directory
mkdir -p public_deploy
rm -rf public_deploy/*

echo "📂 Created public_deploy directory"

# 2. Build Admin Panel (Web)
echo "📦 Building Admin Panel..."
cd backend/admin
npm install
npm run build
cp -r build/* ../../public_deploy/
cd ../..
echo "✅ Admin Panel Built and Copied"

# 3. Build Student App (Flutter Web)
echo "📦 Building Student App..."
cd apps/student
flutter build web --base-href "/student/" --release
mkdir -p ../../public_deploy/student
cp -r build/web/* ../../public_deploy/student/
cd ../..
echo "✅ Student App Built and Copied"

# 4. Build Driver App (Flutter Web)
echo "📦 Building Driver App..."
cd apps/driver
flutter build web --base-href "/driver/" --release
mkdir -p ../../public_deploy/driver
cp -r build/web/* ../../public_deploy/driver/
cd ../..
echo "✅ Driver App Built and Copied"

echo "🎉 Deployment Prep Complete!"
echo "👉 Run 'firebase deploy --only hosting' to deploy."
