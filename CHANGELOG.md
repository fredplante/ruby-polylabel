## [Unreleased]

## [0.2.0] - 2026-12-27

Port the improvements of polylabel 2.1.0. Results can differ slightly from 0.1.1, within `precision`.

- Require Ruby 3.3 or later. Version 0.1.1 remains available for older versions.
- Compute results much faster, especially on polygons with many points
- Fix extremely long computations on polygons much thinner than `precision`
- Never return a point outside the polygon, which could happen with a coarse `precision`
- Allow pqueue 2.2 and any later 2.x version
- Raise an `ArgumentError` when a coordinate is not finite, or when `precision` is negative
- `distance` is now always a float
- Remove `Polylabel.get_centroid_cell` and make `Polylabel::Cell` private. Neither was documented.

## [0.1.1] - 2026-12-27

- Fix wrong results (position and distance) when polygon coordinates are integers
- Raise an `ArgumentError` when the polygon or its outer ring is empty
- Returned `x` and `y` are now always floats
- Coordinates given as numeric strings are now accepted
- Document the Ruby version support policy
- Include the copyright notice of the original Mapbox implementation

## [0.1.0] - 2022-01-09

- Initial release
