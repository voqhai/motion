# Curic Motion

A quick SketchUp plugin made for creating Black Friday promotional videos. Built in a rush, but it works! 🎉

## Features

- **RotateAnimation**: Rotation with easing support
- **MoveAnimation**: Movement with random directions  
- **TextPillar**: 3D text pillars with twisted orientation

**Demo video**: https://www.youtube.com/watch?v=f-IT_x5cp4k

## Usage

```ruby
# Create text pillars
pillars = CURIC::Motion::TextPillar.create_random_stage(
  count: 20,
  stage_size: [5000.mm, 5000.mm],
  min_height: 1500.mm,
  max_height: 3000.mm
)

# Apply animation via menu: Tools > Curic > Motion > Run Motion
# Or via Ruby Console:
animation = CURIC::Motion::RotateAnimation.new(
  pillars,
  duration: 120,
  turns: 2.0,
  easing: :ease_in_out_cubic
)
Sketchup.active_model.active_view.animation = animation
```