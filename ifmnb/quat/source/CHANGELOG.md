# Changelog

All notable changes to the `quat` package. From `0.1.0` the package follows
[Semantic Versioning](https://semver.org/) and this file follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

Earlier releases used date-based Wally versions (`2609.x`). The entries below
were reconstructed from the published Wally packages and the repository
history; the GitHub repository has no tags or release objects for them.

## [0.2.0] - 2026-11-29

### Added

- `from_matrix(right, up, back)`: builds a quaternion from an orthonormal basis
  supplied as matrix columns. `nil` vectors fall back to `+X`, `+Y` and `+Z`,
  so `from_matrix()` is the identity. The result goes through
  `from_components`, so it is canonicalized (`w >= 0`).
- Tests for the `from_matrix` basis order, argument defaults, component layout,
  `to_matrix` round-trip and float32 accuracy (48 tests total).

### Changed

- Documentation now states the left-handed ZYX convention and shows how to pass
  a Roblox `CFrame` basis (`RightVector`, `UpVector`, `-LookVector`).

## [0.1.0] - 2026-11-29

### Added

- `from_components(...)`: builds a quaternion from the 12 numbers returned by
  `CFrame:GetComponents()` (position is ignored).
- `to_components(q)`: returns the nine rotation numbers in the same
  column-major order as `CFrame:GetComponents()`.
- `to_matrix(q)`: returns the `right`, `up` and `back` basis vectors.
- `apply(q, v, inverse?)`: rotates a vector, optionally by the inverse rotation.
- `multiply(a, b)`: quaternion composition; `apply(multiply(a, b), v)` equals
  `apply(a, apply(b, v))`.
- `canonical_w(v)` and `canonical_w(x, y, z)`: reconstructs the implicit `w`.
- `tests/`: dependency-free test suite (43 tests), accuracy checks against
  double-precision references and a benchmark against the RbxUtil Quaternion
  reference. See `src/quat/tests/README.md`.

### Changed

- **Breaking:** `rotate` was renamed to `rotate_towards` to match the operation
  it performs and the RbxUtil name (`RotateTowards`).
- **Breaking:** the exported types are now `quaternion` and `library` instead of
  `Quaternion` and `Library`.
- `euler` now returns the inverse of `from_euler` (`qy * qx * qz`) instead of a
  different Euler convention. It uses `asin`/`atan2` and has a gimbal-lock
  branch that returns `z = 0`.
- `create` now normalizes or rescales the vector part as a whole. The old
  implementation clamped `x`, `y` and `z` independently, which could produce a
  non-unit, non-canonical result.
- `from_axis` defaults changed: a `nil` or zero axis falls back to `+Y`, and a
  `nil` angle means `0` (identity). Previously the axis defaulted to `(1, 1, 1)`
  and the angle to `1`.
- `from_looked` now projects the up vector onto the plane perpendicular to the
  look direction and handles a collinear up vector with a fallback axis instead
  of returning `NaN`.
- `from_euler`, `from_looked`, `multiply`, `slerp`, `rotate_towards` and
  `from_components` now canonicalize the sign of the stored rotation: when the
  computed `w` is negative, the vector part is negated too.
- `euler` documentation now states that rotations are stored canonically
  (`w >= 0`), so an equivalent angle triple may be returned when the scalar
  part is negative.

### Fixed

- `from_euler` and `multiply` stored the conjugate rotation when the computed
  `w` was negative: `w` is reconstructed as `sqrt(1 - |v|^2) >= 0`, so the
  vector part must be flipped with it. Example: `from_euler(2, -2, 2)` used to
  rotate a unit axis with an error of `1.1`; it now matches a double-precision
  reference within `5e-8`.
- `euler` was not the inverse of `from_euler`; the old extraction mixed a
  different axis order and produced up to ~`0.88 rad` of rotation error.
- `from_looked` could divide by zero or return a non-orthonormal matrix when the
  up vector was collinear with the look direction.

### Performance

- Stored size remains 16 bytes per quaternion (three `float32` components in a
  native `vector`) versus 192 bytes for the RbxUtil reference (frozen table plus
  metatable per result): 12x less memory and no heap allocation per operation.
- With `-O2 --codegen`, the benchmark is 1.3x–5.9x faster per operation on
  constructors, `apply`, `multiply`, `normalize`, `slerp`, `rotate_towards`,
  `dot`, `magnitude`, `euler` and `axis`; reading `w` (`scalar()`) remains
  slower than RbxUtil's stored `.W`.
- The whole benchmark sum is 2.8x faster with codegen. Because the reference
  still allocates a table per result and the benchmark shim cannot model
  Roblox's C++ `Vector3`/`CFrame`, treat the practical advantage on
  allocation-heavy workloads as roughly an order of magnitude (≈10x); this is a
  memory/allocation claim, not a per-call CPU claim.

## [0.0.2] - 2026-11-06

### Changed

- Versioning switched from the Wally `2609.x` scheme to SemVer. 
- License changed from GPLv3 to MPLv2.
- Packaging migrated from `wally.toml`/`package.json` to Crater (`crater.json`/`crater.settings.json`). Crater metadata version in the repository; Wally's newest publish is `2609.23.1`. The quaternion source is unchanged from `2609.23.1`.
- Removed the `ifmnb/basis` package; `ifmnb/quat` is the remaining package.

## [2609.23.1] - 2026-09-23

### Fixed

- `slerp` could return a quaternion with a negative scalar part (`w < 0`).
  The result is now canonicalized by negating `x`, `y` and `z`, matching the
  representation used by the rest of the library.

### Changed

- Reformatted the `slerp` implementation for readability; no API changes.

## [2609.23.0] - 2026-09-23

### Fixed

- `from_looked` returned non-unit quaternions in the `trace > 0` branch: it
  multiplied the off-diagonal terms by `sqrt(trace + 1)` instead of dividing by
  `2 * sqrt(trace + 1)` (the same bug is still present in RbxUtil's
  `lookRotation`). The function now uses the standard four-branch trace
  construction.
- `from_looked` can no longer return a quaternion with `w < 0`; the result is
  canonicalized before being stored.

## [2609.1.1] - 2026-09-01

### Changed

- Package entry point renamed from `Quat.luau` to `init.luau`, so the module
  resolves as the package folder. The source code is identical to `2609.1.0`.

## [2609.1.0] - 2026-08-31

### Added

- First public Wally release, licensed under GPLv3.
- Half-quaternion representation: `export type Quaternion = vector` with only
  `x`, `y` and `z` stored; `w` is reconstructed as
  `sqrt(max(0, 1 - |v|^2))`.
- Constructors: `create`, `from_euler`, `from_axis`, `from_looked`.
- Operations: `scalar`, `dot`, `slerp`, `angle`, `rotate`, `euler`, `axis`,
  `inverse`, `normalize`, `magnitude`.
- Works on Luau's native `vector` type without `Vector3`, `CFrame` or any other
  Roblox type.

### Known Issues

- `from_looked` could return non-unit quaternions in the `trace > 0` branch (fixed in `2609.23.0`), `slerp` could return `w < 0` (fixed in `2609.23.1`), and `euler` was not the inverse of `from_euler` (fixed in `0.1.0`).