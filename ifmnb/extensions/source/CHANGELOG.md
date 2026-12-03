# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026.12.03

### Added
- Initial release of Luau extensions modules
- `bbuffer` module with `max_int_32` and `max_uint_32` constants
- `vvector` module with vector utility functions:
  - `transform(...)` - Transform values into vectors
  - `is_float(...)` - Check if vector has float components
  - `is_nan(...)` - Check for NaN components in vector
  - `is_inf(...)` - Check for infinite components in vector
  - `is_finite(...)` - Check if vector is finite/valid
  - `is_vector(...)` - Check if value is a vector
- `ttable` module with comprehensive table utilities:
  - `analyze()` - Table statistics and analysis
  - `combine()` - Merge tables with conflict resolution
  - `copy()` / `scan()` - Deep copy with/without metatable
  - `fix()` / `fixed()` - Remove holes from arrays
  - `holes()` / `dump()` - Hole detection and listing
  - `find()` - Universal value search
  - `equals()` / `same()` / `conflictable()` - Table comparison
  - `toggle()` / `frem()` - Array element manipulation
  - `pickof()` / `pickdo()` / `pickmap()` - Key value extraction
  - `putmap()` / `putdo()` - Lazy memoization utilities
  - `moddo()` / `write()` - Table modification
  - `readv()` / `readk()` - Value and key reading