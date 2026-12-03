# Luau Extensions

A collection of utility extensions for the standard Luau libraries, providing enhanced functionality for working with tables and vectors in Roblox and other Luau environments.

## Features

### `bbuffer`

A simple module providing buffer constants for maximum integer and unsigned integer values:

- `max_int_32` - Maximum 32-bit signed integer (2,147,483,647)
- `max_uint_32` - Maximum 32-bit unsigned integer (4,294,967,295)

### `vvector` (Vector Extensions)

An extension to the standard `vector` library with utility functions for vector operations:

- `transform(...)` - Transforms incoming values into vectors. Automatically handles array-based vectors, UPPERCASE-named vectors (X, Y, Z), and passthrough for existing vectors.
- `is_float(...)` - Checks if a vector contains only long values (no `.f` or `.d` suffix).
- `is_nan(...)` - Checks if any component of a vector is NaN.
- `is_inf(...)` - Checks if any component of a vector is infinite (positive or negative).
- `is_finite(...)` - Checks if a vector is valid with only number components.
- `is_vector(...)` - Checks if a value is a vector or vector-like.

### `ttable` (Table Extensions)

A comprehensive extension to the standard `table` library with advanced table operations:

#### Analysis
- `analyze(tbl)` - Returns statistics about a table (length, count, holes, max index, contiguity)

#### Utilities
- `combine(t0, t1)` - Combines two tables, with t1's values overwriting t0 for conflicting keys
- `copy(t0)` - Deep copy of a table without metatable
- `scan(t0)` - Deep copy of a table with metatable

#### Hole Handling
- `fix(t0)` - Removes holes from an array in-place
- `fixed(t0)` - Returns a copy with holes removed
- `holes(t0)` - Returns count of holes in a table
- `dump(t0)` - Returns list of hole positions in a table

#### Search & Comparison
- `find(t0, ...)` - Universal search for values in tables and dictionaries
- `equals(t0, ...)` - Checks if tables have matching types for shared keys
- `same(t0, ...)` - Checks if all specified keys exist in the table
- `conflictable(t0, ...)` - Checks for potential key conflicts between tables

#### Key-Value Operations
- `toggle(t0, ...)` - Adds or removes values from an array
- `frem(t0, ...)` - Finds and removes specified elements, returns success booleans
- `pickof(from, ...)` - Safely extracts values by keys (returns nil if missing)
- `pickdo(from, f, ...)` - Extracts values and applies a transform function
- `pickmap(from, f, ...)` - Chain key lookups and applies a function

#### Memoization & Caching
- `putmap(from, f, ...)` - Lazy computation with reverse mapping (two-way lookup)
- `putdo(from, f, ...)` - Lazy computation with direct caching

#### Modification
- `moddo(from, f, ...)` - Modifies existing values with a transform function
- `write(from, f, ...)` - Generates key-value pairs for allocation

#### Reading
- `readv(from)` - Reads all values from a table
- `readk(from)` - Reads all keys from a table

## Installation

This module is part of the [LuauAlgorithm](https://github.com/ifmnb/LuauAlgorithm) repository. Clone or include the repository in your project. You can also get this package by Crater.

## Usage

```lua
local ttable = require(path.to.extensions.src.ttable)
local vvector = require(path.to.extensions.src.vvector)
local bbuffer = require(path.to.extensions.src.bbuffer)

-- Use bbuffer constants
print(bbuffer.max_int_32)  -- 2147483647

-- Use vvector utilities
local v = vector.new(1, 2, 3)
print(vvector.is_nan(v))  -- false

-- Use ttable utilities
local arr = {1, nil, 3}
local stats = ttable.analyze(arr)
print(stats.holes)  -- 1

local fixed = ttable.fixed(arr)
print(#fixed)  -- 2
```

## API Reference

### Types

- `bbuffer` - Object with max integer constants
- `vvector` - Object with vector utility functions
- `ttable` - Extended table library object
- `library` - Type alias for the ttable extended library
- `tstats` - Statistics object from `ttable.analyze()`

## License

Mozilla Public License 2.0 - See [LICENSE.md](../../LICENSE.md) for details.
