#!/bin/bash
## Do not forget to make it executable by chmod +x _update.sh 
## USAGE: 
##   - With commit message: ./update.sh "commit message here"
##   - Without commit message: ./update.sh Uses COMMIT_MSG below


# Default commit message (used if not provided via command line)
COMMIT_MSG="Updates to workflow"

# Use command line argument if provided, otherwise use default
if [ $# -ge 1 ] && [ -n "$1" ]; then
    MSG="$1"
    echo "Using commit message from command line argument"
else
    MSG="$COMMIT_MSG" 
    echo "Using commit message"
fi

# Check if commit message is empty (should not happen with default)
if [ -z "$MSG" ]; then
    echo "Error: Commit message is empty."
    echo "Usage: $0 [commit_message]"
    echo "If no commit message is provided, a default will be used."
    exit 1
fi


# 1. Stage all changes
echo "1. Staging all changes (git add --all)..."
git add --all

# 2. Commit the staged changes in local computer with the provided message
echo "2. Committing with the provided message..."
git commit -m "$MSG"

# Check if the commit was successful (i.e., if there were changes to commit)
if [ $? -ne 0 ]; then
    echo "Warning: No changes detected or commit failed. Aborting push."
    exit 1
fi

# 3. Push to GitHub
echo "3. Pushing changes to remote..."
git push origin main
## If some files are more recent on GH part we can do
## git pull --rebase origin main
## before git push, or if we want to overwrite the remote with our local changes we can do
## git push --force origin main

# Above commnds mean: Upload the commits that are on my local computer's main 
# branch to the remote server (named origin, which is your GitHub repository)
### USEFUL GIT COMMANDS:
## a. To see the files that will be committed:
# git status 
## b. To see the changes made to files before committing:
# git diff
## c. To undo the last commit but keep the changes staged:
# git reset --soft HEAD~1
## d. To undo the last commit and unstage the changes:
# git reset --hard HEAD~1
## e. To remove unwanted files from the repository (e.g., .DS_Store, .Rproj, .Rhistory):    
# git rm --cached .DS_Store
# git rm --cached *.Rproj
# git rm --cached */.Rhistory
## f. Remove all files matching patterns from Git history (use with caution):
# # Use git rm --cached with find
# find . -name ".DS_Store" -type f -exec git rm --cached {} \;
# find . -name "*.Rproj" -type f -exec git rm --cached {} \;
# find . -name ".Rhistory" -type f -exec git rm --cached {} \;
# # Then commit and push the changes (otherwise these files in the remote repo will remain)
# git commit -m "Remove unwanted files from repository"
# git push origin main