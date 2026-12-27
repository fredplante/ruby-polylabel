# frozen_string_literal: true

module Polylabel
  # x, y:    cell center
  # h:       half the cell size
  # d:       distance from cell center to polygon
  # max:     max distance to polygon within a cell
  # segment: polygon segment nearest to the cell center, a good starting point for its child cells
  Cell = Struct.new(:x, :y, :h, :d, :max, :segment)
  private_constant :Cell
end
