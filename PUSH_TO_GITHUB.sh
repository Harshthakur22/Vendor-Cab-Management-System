#!/bin/bash

# Script to push project to GitHub
# Repository: https://github.com/Harshthakur22/Cab-Vendor-Management

echo "════════════════════════════════════════════════════════════"
echo "📤 Pushing to GitHub..."
echo "════════════════════════════════════════════════════════════"
echo ""

# Check if we're in the right directory
if [ ! -f "pom.xml" ]; then
    echo "❌ Error: Please run this script from the project root directory"
    exit 1
fi

# Check if git is initialized
if [ ! -d ".git" ]; then
    echo "❌ Error: Git repository not initialized"
    exit 1
fi

# Check if remote is configured
if ! git remote get-url origin > /dev/null 2>&1; then
    echo "❌ Error: Remote repository not configured"
    exit 1
fi

echo "✅ Repository: https://github.com/Harshthakur22/Cab-Vendor-Management"
echo ""

# Try to push
echo "Attempting to push to GitHub..."
echo ""

if git push -u origin master 2>&1; then
    echo ""
    echo "════════════════════════════════════════════════════════════"
    echo "✅ SUCCESS! Project uploaded to GitHub!"
    echo "════════════════════════════════════════════════════════════"
    echo ""
    echo "View your repository at:"
    echo "https://github.com/Harshthakur22/Cab-Vendor-Management"
    echo ""
else
    echo ""
    echo "════════════════════════════════════════════════════════════"
    echo "❌ Push failed - Authentication required"
    echo "════════════════════════════════════════════════════════════"
    echo ""
    echo "Please authenticate using one of these methods:"
    echo ""
    echo "METHOD 1: Personal Access Token (Recommended)"
    echo "  1. Visit: https://github.com/settings/tokens"
    echo "  2. Generate new token (classic) with 'repo' scope"
    echo "  3. Copy the token"
    echo "  4. Run: git push -u origin master"
    echo "  5. Username: Harshthakur22"
    echo "  6. Password: [paste your token]"
    echo ""
    echo "METHOD 2: GitHub CLI"
    echo "  brew install gh"
    echo "  gh auth login"
    echo "  git push -u origin master"
    echo ""
    echo "METHOD 3: SSH"
    echo "  git remote set-url origin git@github.com:Harshthakur22/Cab-Vendor-Management.git"
    echo "  git push -u origin master"
    echo ""
fi

