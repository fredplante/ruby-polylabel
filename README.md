# Ruby-Polylabel

[![Gem Version](https://img.shields.io/gem/v/ruby-polylabel.svg?style=flat)](https://rubygems.org/gems/ruby-polylabel)
[![CI](https://github.com/fredplante/ruby-polylabel/actions/workflows/ci.yml/badge.svg)](https://github.com/fredplante/ruby-polylabel/actions/workflows/ci.yml)

This is a ruby port of Mapbox's polylabel algorithm.

- Original repo: https://github.com/mapbox/polylabel
- Blog post: https://www.mapbox.com/blog/polygon-center/

## Installation

Add this line to your application's Gemfile:

```ruby
gem "ruby-polylabel"
```

And then execute:

    $ bundle install

Or install it yourself as:

    $ gem install ruby-polylabel

## Usage

```ruby
require "polylabel"

Polylabel.compute([[[0, 0], [1, 0], [2, 0], [0, 0]]]) # => {:x=>0.0, :y=>0.0, :distance=>0.0}

Polylabel.compute([[[0, 0], [1, 0], [1, 1], [0, 1], [0, 0]]]) # => {:x=>0.5, :y=>0.5, :distance=>0.5}
```

`compute` takes an optional second argument, `precision` (default `1.0`), in the same unit as the coordinates. The returned distance is at most `precision` below the best possible one. Pass a smaller value for small polygons, such as ones in degrees:

```ruby
Polylabel.compute(polygon, 0.0001)
```

Smaller values take longer to compute, above all on long and thin polygons.

The results are equivalent to those of polylabel 2.1.0, but not always identical. When several points are about equally good, a different one may be returned. When the polygon is thinner than `precision`, the original returns a point with a distance of 0, while this gem still looks for a better one.

## Supported Ruby versions

The supported versions are the ones [maintained by the Ruby core team](https://www.ruby-lang.org/en/downloads/branches/), currently 3.3, 3.4, 4.0 and 4.1.

On Ruby 2.6 to 3.2, Bundler installs version 0.1.1, the last one to support them.

Raising the minimum Ruby version is never done in a patch release, and is always noted in the [changelog](CHANGELOG.md).

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/fredplante/ruby-polylabel.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT). It is a port of Mapbox's polylabel, which is released under the ISC License; see [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt).
