# frozen_string_literal: true

require "test_helper"
require "json"
require "timeout"

class PolylabelTest < Minitest::Test
  def test_short
    short = JSON.parse(File.read("test/fixtures/short.json"))

    result = Polylabel.compute(short, 1)

    assert_equal(3317.546875, result[:x])
    assert_equal(1330.796875, result[:y])
    assert_equal(5.4406249999999545, result[:distance])
  end

  def test_finds_pole_of_inaccessibility_for_water1_and_precision_1
    water1 = JSON.parse(File.read("test/fixtures/water1.json"))

    result = Polylabel.compute(water1, 1)

    assert_equal(3865.85009765625, result[:x])
    assert_equal(2124.87841796875, result[:y])
    assert_equal(288.8493574779127, result[:distance])
  end

  def test_finds_pole_of_inaccessibility_for_water1_and_precision_50
    water1 = JSON.parse(File.read("test/fixtures/water1.json"))

    result = Polylabel.compute(water1, 50)

    assert_equal(3854.296875, result[:x])
    assert_equal(2123.828125, result[:y])
    assert_equal(278.5795872381558, result[:distance])
  end

  def test_finds_pole_of_inaccessibility_for_water2_and_default_precision
    water2 = JSON.parse(File.read("test/fixtures/water2.json"))

    result = Polylabel.compute(water2)

    assert_equal(3263.5, result[:x])
    assert_equal(3263.5, result[:y])
    assert_equal(960.5, result[:distance])
  end

  # Expected values come from the original JavaScript implementation (v1.1.0)
  def test_integer_coordinates_are_not_truncated
    integers = [[[10, 8], [1, 0], [8, 10], [10, 8]]]
    floats = [[[10.0, 8.0], [1.0, 0.0], [8.0, 10.0], [10.0, 8.0]]]

    [integers, floats].each do |polygon|
      result = Polylabel.compute(polygon, 0.1)

      assert_in_delta(8.171875, result[:x], 1e-9)
      assert_in_delta(8.015625, result[:y], 1e-9)
      assert_in_delta(1.2262184134653793, result[:distance], 1e-9)
    end
  end

  # The bounding box corner (0, 0) is not part of this polygon
  def test_returns_a_vertex_of_polygons_without_area
    assert_equal({ x: 1.0, y: 5.0, distance: 0.0 }, Polylabel.compute([[[3, 5], [1, 5], [2, 5]]]))
  end

  def test_polygons_much_thinner_than_the_precision
    result = Timeout.timeout(5) { Polylabel.compute([[[0, 0], [1_000_000, 0], [1_000_000, 0.01], [0, 0.01]]]) }

    assert_in_delta(500_000, result[:x], 1e-6)
    assert_in_delta(0.005, result[:y], 1e-9)
    assert_in_delta(0.005, result[:distance], 1e-9)
  end

  def test_small_polygons_with_the_default_precision
    result = Polylabel.compute([[[2.25, 48.81], [2.42, 48.81], [2.41, 48.90], [2.27, 48.90]]])

    assert_in_delta(0.045, result[:distance], 1e-9)
  end

  # The centroid and the center of the bounding box are both outside this polygon
  def test_small_concave_polygons_with_the_default_precision
    u_shape = [[[2, 48], [2.3, 48], [2.3, 48.1], [2.2, 48.1], [2.2, 48.02], [2.1, 48.02], [2.1, 48.1], [2, 48.1]]]

    result = Polylabel.compute(u_shape)

    assert_in_delta(0.05, result[:distance], 1e-9)
    assert_in_delta(signed_distance(u_shape, result), result[:distance], 1e-9)
  end

  def test_never_returns_a_point_outside_the_polygon
    c_shape = [[[0, 0], [100, 0], [100, 10], [10, 10], [10, 90], [100, 90], [100, 100], [0, 100]]]

    [1, 10, 50, 100, 200].each do |precision|
      result = Polylabel.compute(c_shape, precision)

      assert_operator(result[:distance], :>=, 0, "precision #{precision}")
      assert_in_delta(signed_distance(c_shape, result), result[:distance], 1e-9)
    end
  end

  # Rings have more points than Outline::BLOCK_SIZE, to check that skipping blocks is harmless
  def test_distance_is_exact_on_large_polygons_with_holes
    random = Random.new(42)

    20.times do
      polygon = [
        random_ring(random, 0, 0, 100, 150),
        random_ring(random, 40, 0, 15, 70),
        random_ring(random, -30, 30, 15, 10)
      ]
      result = Polylabel.compute(polygon, 0.5)

      assert_operator(result[:distance], :>, 0)
      assert_in_delta(signed_distance(polygon, result), result[:distance], 1e-9)
    end
  end

  def test_result_is_within_precision_of_the_best_distance
    random = Random.new(42)

    40.times do
      polygon = [random_ring(random, 0, 0, 100, 40), random_ring(random, 20, 10, 25, 10)]
      best = Polylabel.compute(polygon, 0.01)[:distance]

      [2, 10, 30].each do |precision|
        assert_operator(best - Polylabel.compute(polygon, precision)[:distance], :<=, precision)
      end
    end
  end

  # Points share many coordinates, to cover queries aligned with vertices, edges and block boundaries
  def test_outline_distance
    random = Random.new(42)
    grid_point = -> { [random.rand(0..24) / 8.0, random.rand(0..24) / 8.0] }

    [3, 33, 80].each do |size|
      5.times do
        polygon = [Array.new(size) { grid_point.call }]
        outline = Polylabel.const_get(:Outline).new(polygon)

        100.times do
          x, y = grid_point.call
          distance, = outline.distance(x, y, -Float::INFINITY, nil)

          assert_in_delta(signed_distance(polygon, { x: x, y: y }), distance, 1e-9)
        end
      end
    end
  end

  def test_accepts_rings_that_are_not_arrays
    ring = Struct.new(:a, :b, :c, :d).new([0, 0], [7, 1], [6, 6], [1, 5])

    assert_equal(Polylabel.compute([ring.to_a], 0.1), Polylabel.compute([ring], 0.1))
  end

  def test_does_not_modify_its_input
    polygon = [[[0, 0], [3, 0], [3, 3], [0, 3], [0, 0]]]

    Polylabel.compute(polygon)

    assert_equal("[[[0, 0], [3, 0], [3, 3], [0, 3], [0, 0]]]", polygon.inspect)
  end

  def test_raises_on_coordinates_that_are_not_finite
    [Float::INFINITY, -Float::INFINITY, Float::NAN].each do |value|
      [[[[value, 0], [10, 0], [10, 10]]], [[[0, value], [10, 0], [10, 10]]]].each do |polygon|
        assert_raises(ArgumentError) { Timeout.timeout(5) { Polylabel.compute(polygon) } }
      end
    end
  end

  def test_raises_on_invalid_precisions
    [-1, -0.5, Float::NAN].each do |precision|
      assert_raises(ArgumentError) { Timeout.timeout(5) { Polylabel.compute([[[0, 0], [9, 0], [9, 9]]], precision) } }
    end
  end

  def test_raises_on_empty_polygons
    assert_raises(ArgumentError) { Polylabel.compute([]) }
    assert_raises(ArgumentError) { Polylabel.compute([[]]) }
  end

  def test_works_on_degenerate_polygons
    result = Polylabel.compute([[[0, 0], [1, 0], [2, 0], [0, 0]]])

    assert_equal(0, result[:x])
    assert_equal(0, result[:y])
    assert_equal(0, result[:distance])

    result = Polylabel.compute([[[0, 0], [1, 0], [1, 1], [1, 0], [0, 0]]])

    assert_equal(0, result[:x])
    assert_equal(0, result[:y])
    assert_equal(0, result[:distance])
  end

  private

  def random_ring(random, center_x, center_y, radius, size)
    Array.new(size) do |i|
      angle = 2 * Math::PI * i / size
      r = radius * random.rand(0.6..1.0)
      [center_x + r * Math.cos(angle), center_y + r * Math.sin(angle)]
    end
  end

  # Straightforward version of the distance computation, to compare results with
  def signed_distance(polygon, point)
    x = point[:x]
    y = point[:y]
    edges = polygon.flat_map { |ring| ring.zip(ring.rotate) }

    crossings = edges.count do |(ax, ay), (bx, by)|
      (ay > y) != (by > y) && x < (bx - ax) * (y - ay) / (by - ay).to_f + ax
    end
    distance = edges.map do |(ax, ay), (bx, by)|
      dx = bx - ax
      dy = by - ay
      length_sq = dx * dx + dy * dy
      t = length_sq.zero? ? 0 : (((x - ax) * dx + (y - ay) * dy) / length_sq.to_f).clamp(0, 1)
      Math.hypot(x - ax - t * dx, y - ay - t * dy)
    end.min

    crossings.odd? ? distance : -distance
  end
end
