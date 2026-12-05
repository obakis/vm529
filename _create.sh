#!/bin/bash
# Do not forget to make it executable by chmod +x _create.sh 
#########################################################
## SCRIPT: _create.sh
## PURPOSE: Initial Git Setup, Connection, and First Commit
#########################################################

# Define the repository URL and branch name
REPO_URL="https://github.com/obakis/vm529.git"

echo "--- Starting Initial Git Setup and Commit for vm529 ---"
echo "Repository URL: $REPO_URL"
echo ""

# 1. Initialize Git Locally 
git init

# 2. Add Your GitHub Repository as the "Remote" 
git remote add origin "$REPO_URL"

# 3. Verify the Remote is Set
echo "3. Verifying remote configuration"
git remote -v

# 4. Stage and commit your package files: 
echo "4. Staging all files and creating initial commit..."
git add --all
git commit -m "Initial commit of vm529 package"

# 5. rename the default branch to 'main' (if not already named so)
git branch -M main

# 6. Push your local commits to GitHub
echo "Pushing local history directly"
git push -u origin main

echo ""
echo "Initial Commit Complete! "

