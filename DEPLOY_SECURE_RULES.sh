#!/bin/bash

# 🔐 Deploy Secure Firestore Rules
# This script will backup current rules and deploy new secure rules

echo "========================================"
echo "🔐 Deploying Secure Firestore Rules"
echo "========================================"
echo ""

# Step 1: Backup current rules
echo "📦 Step 1: Backing up current rules..."
if [ -f "firestore.rules" ]; then
    cp firestore.rules firestore.rules.backup.$(date +%Y%m%d_%H%M%S)
    echo "✅ Backup created: firestore.rules.backup.$(date +%Y%m%d_%H%M%S)"
else
    echo "⚠️  No existing rules found (first time deployment)"
fi
echo ""

# Step 2: Validate rules file exists
echo "🔍 Step 2: Validating rules file..."
if [ ! -f "firestore.rules" ]; then
    echo "❌ Error: firestore.rules file not found!"
    exit 1
fi
echo "✅ Rules file found"
echo ""

# Step 3: Show rules summary
echo "📋 Step 3: Rules Summary"
echo "------------------------"
grep -c "match /" firestore.rules | xargs echo "Total collections covered:"
grep -c "function " firestore.rules | xargs echo "Helper functions defined:"
echo ""

# Step 4: Deploy to Firebase
echo "🚀 Step 4: Deploying to Firebase..."
echo ""
read -p "⚠️  Are you sure you want to deploy? (y/n): " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "📤 Deploying rules..."
    firebase deploy --only firestore:rules
    
    if [ $? -eq 0 ]; then
        echo ""
        echo "========================================"
        echo "✅ Deployment Successful!"
        echo "========================================"
        echo ""
        echo "📋 Next Steps:"
        echo "1. Test Student QR Login"
        echo "2. Test Teacher Login"
        echo "3. Test Admin Login"
        echo "4. Test Data Access (read own data)"
        echo "5. Monitor Firebase Console for errors"
        echo ""
        echo "📖 See TEST_NEW_RULES.md for detailed testing plan"
        echo ""
        echo "🔄 Rollback command (if needed):"
        echo "   cp firestore.rules.backup.* firestore.rules"
        echo "   firebase deploy --only firestore:rules"
        echo ""
    else
        echo ""
        echo "========================================"
        echo "❌ Deployment Failed!"
        echo "========================================"
        echo ""
        echo "Please check the error message above"
        echo "Rules file: firestore.rules"
        exit 1
    fi
else
    echo ""
    echo "❌ Deployment cancelled"
    echo ""
fi
