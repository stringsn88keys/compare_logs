# Changelog

## [0.5.1] - 2025-11-18

### Added
- ISO 8601 timestamp format support (e.g., "2025-10-22T23:57:34Z")
- HTTP date format support (e.g., "Wed, 22 Oct 2025 23:57:37 GMT")

## [0.5.0] - 2025-11-18

### Changed
- **Breaking Change**: Config file moved from `.env` to `~/.compare_logs` for simpler, centralized configuration
- Removed dotenv dependency (no longer needed)
- Config file now uses simple line-based format with comments support
- Renamed `.env.example` to `compare_logs.example`

### Improved
- Simplified custom substitution configuration
- Better documentation for configuration options

## [0.4.0] - 2025-11-18

### Added
- Added `--ignore-timings` flag to normalize timing strings (e.g., "1.234 seconds", "5 minutes") to TIMING placeholder

## [0.3.0] - 2025-11-18

### Added
- Added `--ignore-versions` flag to normalize semantic version strings (x.y.z) to VERSION placeholder

## [0.2.0] - 2025-11-18

### Added
- Added `--aggressive` flag to remove all identical lines after normalization, showing only differences
- Support for combining multiple flags

## [0.1.3] - 2025-11-18

### Fixed
- Improved encoding handling with explicit UTF-8 validation after reading files
- Better error handling for invalid byte sequences

## [0.1.2] - 2025-11-18

### Fixed
- Fixed encoding errors when reading UTF-16LE encoded log files
- Added fallback encoding support (UTF-8 → UTF-16LE → binary with scrubbing)

## [0.1.1] - 2025-11-17

### Added
- Custom substitution patterns via `.env` file with `COMPARE_LOGS_SUBSTITUTIONS` environment variable
- Dotenv gem dependency for environment variable support
- Rake tasks for version bumping (`version:bump_patch`, `version:bump_minor`, `version:bump_major`)
- Rake task for changelog generation from git commits (`changelog:generate`)
- GitHub Actions CI workflow for testing on multiple Ruby versions (2.7, 3.0, 3.1, 3.2)
- GitHub Actions release workflow with automatic version bumping, changelog generation, and RubyGems publishing
- `.env.example` file with documentation for custom substitutions
- Comprehensive documentation in README for all new features

### Changed
- Refactored substitution logic to use constant `DEFAULT_SUBSTITUTIONS` array
- Moved hardcoded buildkite path substitution to default substitutions
- Fixed gemspec to use file globbing instead of `git ls-files` for non-git repositories

## [0.1.0] - 2025-11-14

### Added
- Initial release
- Log file comparison with timestamp normalization
- Support for multiple timestamp formats
- GUID normalization
- Command-line interface
- Library API for programmatic use
