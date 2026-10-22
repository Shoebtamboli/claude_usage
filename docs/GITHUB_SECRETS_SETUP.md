# GitHub Secrets Setup Guide

This guide explains how to set up the required secrets for automated gem publishing to RubyGems and GitHub Packages.

## Table of Contents

1. [Getting Your RubyGems API Key](#getting-your-rubygems-api-key)
2. [Understanding GITHUB_TOKEN](#understanding-github_token)
3. [Adding Secrets to GitHub Repository](#adding-secrets-to-github-repository)
4. [Verifying Your Setup](#verifying-your-setup)

---

## Getting Your RubyGems API Key

The `RUBYGEMS_API_KEY` is required to publish gems to [RubyGems.org](https://rubygems.org).

### Step 1: Create a RubyGems Account (if you don't have one)

1. Visit [https://rubygems.org/sign_up](https://rubygems.org/sign_up)
2. Fill in:
   - Email address
   - Username (e.g., `shoebtamboli`)
   - Password
3. Verify your email address

### Step 2: Generate an API Key

1. **Log in to RubyGems.org**
   - Visit [https://rubygems.org/sign_in](https://rubygems.org/sign_in)

2. **Navigate to API Keys**
   - Click your username in the top right
   - Select **"Edit Profile"** from the dropdown
   - OR go directly to: [https://rubygems.org/profile/edit](https://rubygems.org/profile/edit)

3. **Go to API Access Section**
   - Scroll down to find the **"API Access"** section
   - OR click the **"API Keys"** tab

4. **Create New API Key**
   - Click **"New API Key"** or **"Create API Key"**
   - Fill in the form:
     - **Name**: `GitHub Actions - claude_usage` (descriptive name)
     - **Scopes**: Select the appropriate scope
       - ✅ **Push rubygems** (required for publishing)
       - You can also select additional scopes if needed:
         - ⬜ Index rubygems (optional)
         - ⬜ Yank rubygems (optional - allows unpublishing)

5. **Copy the API Key**
   - After clicking **"Create"**, you'll see your API key
   - **⚠️ IMPORTANT**: Copy it immediately! You won't be able to see it again
   - The key looks like: `rubygems_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`

6. **Store Safely (Temporary)**
   - Save it to a password manager or secure note temporarily
   - You'll add it to GitHub Secrets in the next section

### API Key Best Practices

- ✅ Create separate API keys for different purposes (e.g., one for CI/CD, one for local use)
- ✅ Give descriptive names to track where each key is used
- ✅ Rotate keys periodically (e.g., every 6-12 months)
- ✅ Revoke keys immediately if compromised
- ❌ Never commit API keys to your repository
- ❌ Never share API keys in chat, email, or screenshots

---

## Understanding GITHUB_TOKEN

The `GITHUB_TOKEN` is **automatically provided** by GitHub Actions - **you don't need to create it manually**.

### What is GITHUB_TOKEN?

- **Automatic**: GitHub creates it for each workflow run
- **Temporary**: Expires after the workflow completes
- **Scoped**: Has permissions based on your workflow configuration
- **Free**: No setup required

### How It Works

In your workflow file (`.github/workflows/publish.yml`), it's used like this:

```yaml
- name: Publish to GitHub Packages
  if: github.event_name == 'release'
  env:
    GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}  # ← Automatically available
  run: |
    gem push --key github --host https://rubygems.pkg.github.com/Shoebtamboli claude_usage-*.gem
```

### Permissions

The `GITHUB_TOKEN` permissions are configured in the workflow:

```yaml
permissions:
  contents: read      # Read repository contents
  packages: write     # Write to GitHub Packages
```

### When You DON'T Need GITHUB_TOKEN

If you don't want to publish to GitHub Packages, you can:

1. Remove the "Publish to GitHub Packages" step from `publish.yml`
2. Remove the `packages: write` permission
3. Only publish to RubyGems.org

---

## Adding Secrets to GitHub Repository

Now that you have your RubyGems API key, add it to GitHub Secrets.

### Step-by-Step Instructions

#### 1. Navigate to Repository Settings

1. Go to your repository: [https://github.com/Shoebtamboli/claude_usage](https://github.com/Shoebtamboli/claude_usage)
2. Click the **"Settings"** tab (top navigation bar)
   - ⚠️ If you don't see Settings, you may not have admin access to the repository

#### 2. Access Secrets and Variables

1. In the left sidebar, look for **"Security"** section
2. Click **"Secrets and variables"**
3. Click **"Actions"** from the dropdown

You should now see the **"Actions secrets and variables"** page.

#### 3. Add RUBYGEMS_API_KEY Secret

1. Click the **"New repository secret"** button (green button on the right)

2. Fill in the form:
   - **Name**: `RUBYGEMS_API_KEY`
     - ⚠️ Must be EXACTLY this name (case-sensitive)
     - Matches the name in your workflow: `${{ secrets.RUBYGEMS_API_KEY }}`
   
   - **Value**: Paste your RubyGems API key
     - Example: `rubygems_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`
     - ⚠️ Paste the entire key, no quotes, no extra spaces

3. Click **"Add secret"**

4. You should see it listed as `RUBYGEMS_API_KEY` with a green checkmark

#### 4. Verify Secret Was Added

- The secret value will be hidden (shows as `***`)
- You'll see: `RUBYGEMS_API_KEY` in the secrets list
- Updated timestamp shows when it was added

### Alternative: Using GitHub CLI

If you prefer the command line:

```bash
# Install GitHub CLI if not already installed
brew install gh

# Authenticate
gh auth login

# Add the secret
gh secret set RUBYGEMS_API_KEY --body "your-api-key-here"

# Verify it was added
gh secret list
```

---

## Verifying Your Setup

### Test the Workflow Manually

You can test the publish workflow without creating a release:

#### Option 1: Manual Workflow Dispatch (Recommended for Testing)

1. Go to **Actions** tab in your repository
2. Click **"Publish Gem"** workflow in the left sidebar
3. Click **"Run workflow"** dropdown (on the right)
4. Fill in:
   - **Branch**: `main` (or your current branch)
   - **Version**: `0.1.0` (or your gem version)
5. Click **"Run workflow"**

This will:
- ✅ Run tests
- ✅ Build the gem
- ❌ Skip publishing (only runs on release)

#### Option 2: Create a Test Release

1. Go to **Releases** page: [https://github.com/Shoebtamboli/claude_usage/releases](https://github.com/Shoebtamboli/claude_usage/releases)
2. Click **"Draft a new release"**
3. Fill in:
   - **Tag**: `v0.1.0` (must start with `v`)
   - **Title**: `Release 0.1.0`
   - **Description**: Brief changelog
4. Click **"Publish release"**

This will:
- ✅ Trigger the publish workflow
- ✅ Build and test the gem
- ✅ Publish to RubyGems.org
- ✅ Publish to GitHub Packages

### Check Workflow Results

1. Go to **Actions** tab
2. Click on the running workflow
3. Watch the logs for each step
4. Look for:
   - ✅ Green checkmarks = success
   - ❌ Red X = failure (check logs for details)

### Common Issues

#### Issue: "Invalid credentials" when publishing to RubyGems

**Solution:**
- Verify `RUBYGEMS_API_KEY` is spelled correctly in GitHub Secrets
- Regenerate the API key on RubyGems.org
- Ensure the key has "Push rubygems" scope enabled

#### Issue: "Permission denied" when publishing to GitHub Packages

**Solution:**
- Check workflow has `packages: write` permission
- Verify you have admin access to the repository
- Ensure `GITHUB_TOKEN` is being used (should be automatic)

#### Issue: Workflow doesn't trigger on release

**Solution:**
- Ensure release tag starts with `v` (e.g., `v0.1.0`)
- Check the workflow file is on the `main` branch
- Verify workflow syntax is correct (YAML indentation)

---

## Security Best Practices

### For API Keys

1. **Rotate Regularly**: Change your API keys every 6-12 months
2. **Use Separate Keys**: Different keys for CI/CD vs local development
3. **Monitor Usage**: Check RubyGems.org for unexpected gem publishes
4. **Revoke Immediately**: If a key is leaked, revoke it ASAP

### For GitHub Secrets

1. **Never Log Secrets**: GitHub automatically masks them, but be careful
2. **Limit Access**: Only repository admins can see/edit secrets
3. **Audit Regularly**: Review who has access to your repository
4. **Use Environment Secrets**: For organization-wide keys, use organization secrets

### What NOT to Do

❌ **Never commit secrets to your repository**
```ruby
# BAD - Don't do this!
RUBYGEMS_API_KEY = "rubygems_abc123..."
```

❌ **Never share secrets in issues/PRs**
```yaml
# BAD - Don't paste your key in issues
env:
  GEM_HOST_API_KEY: "rubygems_abc123..."  # NEVER!
```

❌ **Never expose secrets in logs**
```bash
# BAD - Don't echo secrets
echo "My API key is: $RUBYGEMS_API_KEY"
```

✅ **Always use GitHub Secrets**
```yaml
# GOOD - Use secrets properly
env:
  GEM_HOST_API_KEY: ${{ secrets.RUBYGEMS_API_KEY }}
```

---

## Quick Reference

### Required Secrets

| Secret Name | Required? | How to Get | Used For |
|-------------|-----------|------------|----------|
| `RUBYGEMS_API_KEY` | ✅ Yes | RubyGems.org → Profile → API Keys | Publishing to RubyGems.org |
| `GITHUB_TOKEN` | ⚠️ Automatic | GitHub provides automatically | Publishing to GitHub Packages |

### Useful Links

- **RubyGems.org Profile**: [https://rubygems.org/profile/edit](https://rubygems.org/profile/edit)
- **GitHub Secrets (this repo)**: [https://github.com/Shoebtamboli/claude_usage/settings/secrets/actions](https://github.com/Shoebtamboli/claude_usage/settings/secrets/actions)
- **GitHub Actions**: [https://github.com/Shoebtamboli/claude_usage/actions](https://github.com/Shoebtamboli/claude_usage/actions)
- **Releases**: [https://github.com/Shoebtamboli/claude_usage/releases](https://github.com/Shoebtamboli/claude_usage/releases)

### Commands

```bash
# Check if secret is set (via GitHub CLI)
gh secret list

# Add secret (via GitHub CLI)
gh secret set RUBYGEMS_API_KEY

# Test workflow manually
# Go to Actions tab → Publish Gem → Run workflow

# Create release (triggers auto-publish)
# Go to Releases → Draft new release → Publish
```

---

## Next Steps

After setting up secrets:

1. ✅ Verify secret is added: [GitHub Secrets](https://github.com/Shoebtamboli/claude_usage/settings/secrets/actions)
2. ✅ Test workflow manually: [Actions Tab](https://github.com/Shoebtamboli/claude_usage/actions)
3. ✅ Create your first release when ready
4. ✅ Watch the publish workflow run
5. ✅ Check your gem on RubyGems.org: [https://rubygems.org/gems/claude_usage](https://rubygems.org/gems/claude_usage)

**Questions?** Open an issue or check the [GitHub Actions documentation](https://docs.github.com/en/actions/security-guides/encrypted-secrets).
