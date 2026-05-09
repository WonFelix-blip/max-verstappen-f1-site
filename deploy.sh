#!/bin/bash
set -e

echo "============================================"
echo "  Max Verstappen F1 Site - Deploy Script"
echo "============================================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check git
git status > /dev/null 2>&1 || { echo -e "${RED}Error: Not a git repository.${NC}"; exit 1; }

echo -e "${YELLOW}Choose deployment method:${NC}"
echo "1) I already created an empty GitHub repo and have the URL"
echo "2) Auto-create GitHub repo (requires Personal Access Token)"
echo ""
read -p "Enter 1 or 2: " method

if [ "$method" == "1" ]; then
    echo ""
    echo "Please create an empty repository on GitHub first:"
    echo "  1. Go to https://github.com/new"
    echo "  2. Enter repository name (e.g., max-verstappen-f1-site)"
    echo "  3. Do NOT initialize with README/license"
    echo "  4. Click 'Create repository'"
    echo "  5. Copy the HTTPS URL (e.g., https://github.com/yourname/repo.git)"
    echo ""
    read -p "Paste your GitHub repo URL: " repo_url

    if [ -z "$repo_url" ]; then
        echo -e "${RED}Error: URL is required.${NC}"
        exit 1
    fi

    git remote remove origin 2>/dev/null || true
    git remote add origin "$repo_url"
    git branch -M main

    echo ""
    echo -e "${YELLOW}Pushing code to GitHub...${NC}"
    git push -u origin main

    echo ""
    echo -e "${GREEN}Code pushed successfully!${NC}"
    echo ""
    echo "Next step: Enable GitHub Pages"
    echo "  1. Go to your repo on GitHub"
    echo "  2. Click Settings -> Pages (left sidebar)"
    echo "  3. Under 'Source', select 'Deploy from a branch'"
    echo "  4. Select 'main' branch and '/ (root)' folder"
    echo "  5. Click Save"
    echo ""
    echo -e "${GREEN}Your site will be live at:${NC}"
    echo "  https://$(echo "$repo_url" | sed 's|https://github.com/||; s|\.git||').github.io"
    echo ""

elif [ "$method" == "2" ]; then
    echo ""
    read -p "Enter your GitHub username: " gh_user
    read -s -p "Enter your GitHub Personal Access Token (classic, with 'repo' scope): " gh_token
    echo ""
    read -p "Enter repository name (e.g., max-verstappen-f1-site): " repo_name

    if [ -z "$gh_user" ] || [ -z "$gh_token" ] || [ -z "$repo_name" ]; then
        echo -e "${RED}Error: All fields are required.${NC}"
        exit 1
    fi

    echo ""
    echo -e "${YELLOW}Creating GitHub repository...${NC}"

    curl -s -X POST \
        -H "Authorization: token $gh_token" \
        -H "Accept: application/vnd.github.v3+json" \
        https://api.github.com/user/repos \
        -d "{\"name\":\"$repo_name\",\"private\":false,\"auto_init\":false}" > /tmp/gh_create_repo.json

    if grep -q '"message"' /tmp/gh_create_repo.json 2>/dev/null; then
        echo -e "${RED}Error creating repository:${NC}"
        cat /tmp/gh_create_repo.json
        exit 1
    fi

    echo -e "${GREEN}Repository created: https://github.com/$gh_user/$repo_name${NC}"

    repo_url="https://github.com/$gh_user/$repo_name.git"
    git remote remove origin 2>/dev/null || true
    git remote add origin "$repo_url"
    git branch -M main

    echo ""
    echo -e "${YELLOW}Pushing code...${NC}"
    git push -u origin main

    echo ""
    echo -e "${YELLOW}Enabling GitHub Pages...${NC}"
    curl -s -X POST \
        -H "Authorization: token $gh_token" \
        -H "Accept: application/vnd.github.v3+json" \
        https://api.github.com/repos/$gh_user/$repo_name/pages \
        -d '{"source":{"branch":"main","path":"/"}}' > /tmp/gh_pages.json

    echo -e "${GREEN}GitHub Pages enabled!${NC}"
    echo ""
    echo -e "${GREEN}Your site will be live in ~2 minutes at:${NC}"
    echo "  https://$gh_user.github.io/$repo_name"
    echo ""

else
    echo -e "${RED}Invalid option.${NC}"
    exit 1
fi

echo "Done!"
