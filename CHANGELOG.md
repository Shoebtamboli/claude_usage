# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.2] - 2025-12-23

### Added
- Initial release of claude_usage gem
- Rails Engine for automatic route mounting
- Service objects for reading Claude Code JSONL files
- LiteLLM pricing integration with automatic fetching and caching
- Cost calculator with tiered pricing support (200k+ tokens)
- Usage aggregator for daily and total usage statistics
- Web UI with modern, responsive design
- JSON API endpoint for programmatic access
- Rake tasks for CLI usage reports
- Rails generator for easy installation
- Configuration system with sensible defaults
- Support for cache creation and read token tracking
- Deduplication of usage entries
- Offline mode for working without internet access
- Comprehensive documentation and guides
- ProjectNameResolver module for shared project name detection
- Formatters module for consistent number and currency formatting
- UsageHelper for view formatting methods
- RuboCop enforcement in CI pipeline
- Rubocop executable in bin directory

### Security
- Path traversal vulnerability protection in FileReader
- Project name validation to prevent directory traversal attacks
- Sanitized exception messages in controller to prevent information leakage
- Input validation for all file operations
- User-friendly error messages that don't expose internal details

### Features
- Automatic detection of Rails app name for project tracking
- Multi-path support for Claude Code directories
- Configurable pricing cache expiry
- Beautiful HTML reports with gradient styling
- Centralized number formatting with comma separators
- Model badge display in reports
- Robust error handling with detailed server-side logging
- DRY code with shared utilities for formatting and project detection

[Unreleased]: https://github.com/Shoebtamboli/claude_usage/compare/v0.1.2...HEAD
[0.1.2]: https://github.com/Shoebtamboli/claude_usage/releases/tag/v0.1.2

