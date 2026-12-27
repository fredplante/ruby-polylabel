# frozen_string_literal: true

require_relative "polylabel/version"
require_relative "polylabel/cell"
require_relative "polylabel/outline"
require "pqueue"

module Polylabel
  SQRT2 = Math.sqrt(2)
  MAX_THIN_CELLS = 1000
  private_constant :SQRT2, :MAX_THIN_CELLS

  def self.compute(polygon, precision = 1.0)
    # work on floats only: dividing integers would truncate and give wrong results
    rings = polygon.map { |ring| ring.map { |p| [Float(p[0]), Float(p[1])] } }

    raise ArgumentError, "polygon must have a non-empty outer ring" if rings.empty? || rings[0].empty?
    raise ArgumentError, "coordinates must be finite numbers" unless rings.flatten.all?(&:finite?)
    raise ArgumentError, "precision must be zero or more" unless precision >= 0

    # find the bounding box of the outer ring
    min_x, max_x = rings[0].map(&:first).minmax
    min_y, max_y = rings[0].map(&:last).minmax
    width = max_x - min_x
    height = max_y - min_y
    cell_size = [width, height].min

    # a polygon without any area: return its leftmost vertex
    if cell_size.zero?
      x, y = rings[0].min
      return { x: x, y: y, distance: 0.0 }
    end

    outline = Outline.new(rings)

    # take centroid as the first best guess
    best_cell = first_guess(rings[0], outline)

    # second guess: bounding box centroid
    bbox_cell = build_cell(outline, min_x + width / 2, min_y + height / 2, 0.0)
    best_cell = bbox_cell if bbox_cell.d > best_cell.d

    # When the polygon is thinner than the precision, no point can beat the guesses by more than that.
    # The original returns a vertex here. Checking the initial cells usually gives a better point, so
    # only stop now if there are too many of them.
    return to_result(best_cell) if cell_size <= precision && [width, height].max > MAX_THIN_CELLS * cell_size

    # a priority queue of cells in order of their "potential" (max distance to polygon)
    cell_queue = PQueue.new { |a, b| a.max > b.max }

    visit = lambda do |x, y, h, parent_segment|
      # A cell is only useful if it can beat the best one or is worth splitting. Both fail once its
      # distance is below this threshold, so the distance computation can stop early.
      slack = h * SQRT2 - precision
      threshold = slack.positive? ? best_cell.d - slack : best_cell.d
      cell = build_cell(outline, x, y, h, threshold, parent_segment)

      cell_queue.push(cell) if cell.max > best_cell.d + precision
      best_cell = cell if cell.d > best_cell.d
    end

    # cover polygon with initial cells
    h = cell_size / 2
    x = min_x
    while x < max_x
      y = min_y
      while y < max_y
        visit.call(x + h, y + h, h, nil)
        y += cell_size
      end
      x += cell_size
    end

    # pick the most promising cell from the queue
    while (cell = cell_queue.pop)
      # stop if there's no chance of a better solution: the other cells are even less promising
      break if cell.max - best_cell.d <= precision

      # split the cell into four cells
      h = cell.h / 2
      visit.call(cell.x - h, cell.y - h, h, cell.segment)
      visit.call(cell.x + h, cell.y - h, h, cell.segment)
      visit.call(cell.x - h, cell.y + h, h, cell.segment)
      visit.call(cell.x + h, cell.y + h, h, cell.segment)
    end

    to_result(best_cell)
  end

  class << self
    private

    def build_cell(outline, x, y, h, threshold = -Float::INFINITY, parent_segment = nil)
      d, segment = outline.distance(x, y, threshold, parent_segment)
      Cell.new(x, y, h, d, d + h * SQRT2, segment)
    end

    # the centroid of the outer ring, or its first vertex if the centroid is outside the polygon
    def first_guess(points, outline)
      area = 0.0
      x = 0.0
      y = 0.0

      b = points[-1]
      points.each do |a|
        f = a[0] * b[1] - b[0] * a[1]
        x += (a[0] + b[0]) * f
        y += (a[1] + b[1]) * f
        area += f * 3
        b = a
      end

      unless area.zero?
        centroid = build_cell(outline, x / area, y / area, 0.0)
        return centroid unless centroid.d.negative?
      end

      build_cell(outline, points[0][0], points[0][1], 0.0)
    end

    def to_result(cell)
      { x: cell.x, y: cell.y, distance: cell.d }
    end
  end
end
