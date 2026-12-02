# Type Base

> A collection of advanced Luau type definitions utilizing negation types, metatable types, and aliased primitives.

## Table of Contents

- [Overview](#overview)
- [Usage](#usage)
- [License](#license)

## Overview

This package provides a set of reusable Luau type aliases and a negation helper built on top of `types.negationof`. It is designed to be consumed **exclusively as a definition file** — i.e. it must be placed in a `definitions` folder and referenced as a `.d.luau` file so that Luau's type checker picks up the aliases without emitting any runtime code.

## Usage

```lua
--!strict

local function describe(x: val): string
    return typeof(x)
end

local function logRef(r: lnk)
    print("Reference kind:", typeof(r))
end

local someFn: fn = function(...) return ... end

local map: tbl = setmetatable({}, { __index = function() return nil end })
```

## License

MPLv2 — see `LICENSE` in the repository root for details.