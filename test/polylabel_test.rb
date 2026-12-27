# frozen_string_literal: true

require "test_helper"
require "json"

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

  def test_accepts_rings_that_are_not_arrays
    ring = Struct.new(:a, :b, :c, :d).new([0, 0], [7, 1], [6, 6], [1, 5])

    assert_equal(Polylabel.compute([ring.to_a], 0.1), Polylabel.compute([ring], 0.1))
  end

  def test_does_not_modify_its_input
    polygon = [[[0, 0], [3, 0], [3, 3], [0, 3], [0, 0]]]

    Polylabel.compute(polygon)

    assert_equal("[[[0, 0], [3, 0], [3, 3], [0, 3], [0, 0]]]", polygon.inspect)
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
end
