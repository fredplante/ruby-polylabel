# frozen_string_literal: true

module Polylabel
  # The edges of a polygon, grouped in blocks of consecutive edges. Each block has a bounding box, so
  # that the ones too far away to matter can be skipped as a whole when computing distances.
  class Outline
    BLOCK_SIZE = 32

    def initialize(rings)
      @blocks = rings.flat_map { |ring| build_blocks(ring) }
    end

    # Returns the signed distance from a point to the outline (negative if outside), and the nearest
    # segment. As soon as the point proves to be within threshold of the outline, stops and returns
    # the threshold instead. The hint is a segment likely to be close, checked first to stop earlier.
    def distance(x, y, threshold, hint)
      threshold_sq = threshold.positive? ? threshold * threshold : -1.0
      min_dist_sq = Float::INFINITY
      nearest = hint

      if hint
        min_dist_sq = segment_dist_sq(x, y, hint[0], hint[1])
        return [threshold, hint] if min_dist_sq <= threshold_sq
      end

      inside = false

      @blocks.each do |min_x, min_y, max_x, max_y, previous, points|
        # lower bound of the distance to any edge in this block
        dx = if x < min_x then min_x - x elsif x > max_x then x - max_x else 0.0 end
        dy = if y < min_y then min_y - y elsif y > max_y then y - max_y else 0.0 end
        too_far = dx * dx + dy * dy >= min_dist_sq

        # whether a ray going right from the point can't cross any edge in this block
        no_crossing = y < min_y || y >= max_y || x > max_x

        next if too_far && no_crossing

        b = previous
        points.each do |a|
          if !no_crossing && (a[1] > y) != (b[1] > y) &&
             x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]
            inside = !inside
          end

          unless too_far
            dist_sq = segment_dist_sq(x, y, a, b)
            if dist_sq < min_dist_sq
              min_dist_sq = dist_sq
              nearest = [a, b]
              return [threshold, nearest] if min_dist_sq <= threshold_sq
            end
          end

          b = a
        end
      end

      dist = Math.sqrt(min_dist_sq)
      [inside || dist.zero? ? dist : -dist, nearest]
    end

    private

    def build_blocks(ring)
      previous = ring[-1]

      ring.each_slice(BLOCK_SIZE).map do |points|
        min_x, max_x = [previous, *points].map(&:first).minmax
        min_y, max_y = [previous, *points].map(&:last).minmax
        block = [min_x, min_y, max_x, max_y, previous, points]
        previous = points[-1]
        block
      end
    end

    def segment_dist_sq(px, py, a, b)
      x = a[0]
      y = a[1]
      dx = b[0] - x
      dy = b[1] - y

      if dx != 0 || dy != 0
        t = ((px - x) * dx + (py - y) * dy) / (dx * dx + dy * dy)

        if t > 1
          x = b[0]
          y = b[1]
        elsif t.positive?
          x += dx * t
          y += dy * t
        end
      end

      dx = px - x
      dy = py - y

      dx * dx + dy * dy
    end
  end
  private_constant :Outline
end
