# Contributing to ClaudeUsage

Thank you for your interest in contributing to ClaudeUsage! This document provides guidelines and instructions for contributing.

## How to Report Bugs

If you find a bug, please [create an issue](https://github.com/Shoebtamboli/claude_usage/issues/new/choose) using the Bug Report template.

**Before submitting a bug report:**
- Check if the issue already exists in [existing issues](https://github.com/Shoebtamboli/claude_usage/issues)
- Run `rake claude_usage:show_project` to verify your setup
- Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for common issues

**Include in your bug report:**
- Ruby and Rails versions
- claude_usage gem version
- Full error message and stack trace
- Steps to reproduce
- Your configuration (if relevant)

## How to Request Features

Have an idea for a new feature? [Create a feature request](https://github.com/Shoebtamboli/claude_usage/issues/new/choose) using the Feature Request template.

## Development Setup

1. Fork the repository
2. Clone your fork:
   ```bash
   git clone https://github.com/YOUR_USERNAME/claude_usage.git
   cd claude_usage
   ```

3. Install dependencies:
   ```bash
   bundle install
   ```

4. Run tests:
   ```bash
   bundle exec rspec
   ```

5. Run RuboCop:
   ```bash
   bundle exec rubocop
   ```

## Making Changes

1. **Create a branch** from `main`:
   ```bash
   git checkout -b feature/your-feature-name
   # or
   git checkout -b fix/your-bug-fix
   ```

2. **Make your changes** following these guidelines:
   - Follow existing code style (enforced by RuboCop)
   - Add tests for new functionality
   - Update documentation if needed
   - Keep commits focused and atomic

3. **Write good commit messages**:
   ```
   Short summary (50 chars or less)

   More detailed explanation if needed. Wrap at 72 characters.
   Explain what and why, not how.

   - Bullet points are fine
   - Use present tense ("Add feature" not "Added feature")
   ```

4. **Run tests and linter**:
   ```bash
   bundle exec rspec
   bundle exec rubocop
   ```

5. **Push to your fork**:
   ```bash
   git push origin feature/your-feature-name
   ```

6. **Create a Pull Request**:
   - Go to the original repository
   - Click "New Pull Request"
   - Select your fork and branch
   - Fill out the PR template
   - Link any related issues

## Code Style

This project uses RuboCop to enforce code style. Run before committing:

```bash
bundle exec rubocop
```

Auto-fix issues when possible:

```bash
bundle exec rubocop -a
```

## Testing

- Write tests for all new features and bug fixes
- Ensure all tests pass before submitting PR
- Aim for good test coverage

Run tests with:

```bash
bundle exec rspec
```

## Documentation

- Update README.md if you change functionality
- Add inline comments for complex logic
- Update CHANGELOG.md following [Keep a Changelog](https://keepachangelog.com/) format

## Pull Request Process

1. Update the README.md with details of changes if applicable
2. Update the CHANGELOG.md under "Unreleased" section
3. Ensure all tests pass and RuboCop checks succeed
4. PR will be reviewed by maintainers
5. Address any feedback from reviewers
6. Once approved, maintainers will merge and release

## Release Process (Maintainers Only)

1. Update version in `lib/claude_usage/version.rb`
2. Update CHANGELOG.md (move unreleased to new version)
3. Commit: `git commit -am "chore: bump version to X.Y.Z"`
4. Create tag: `git tag vX.Y.Z`
5. Push: `git push origin main --tags`
6. GitHub Actions will automatically publish to RubyGems

## Questions?

- Check the [README](README.md)
- Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
- Open an issue for discussion

## Code of Conduct

Please be respectful and constructive in all interactions. We're all here to build something useful together!

---

Thank you for contributing! 🎉
