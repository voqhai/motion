module CURIC
  module Motion
    class MoveAnimation
      attr_accessor :easing_type, :stop

      # Initialize animation with given boxes
      # direction: :forward, :backward, or :random (relative to each object's Z axis)
      def initialize(boxes, duration: 60, distance: 1000.mm, direction: :forward, easing: nil)
        @model  = Sketchup.active_model
        @view   = @model.active_view
        @boxes  = boxes
        @frames = 0
        @stop   = false

        @duration = duration.to_i
        @distance = distance.to_f
        @direction = direction
        @easing_type = easing

        # Save original transformations for reset
        @original_trs = {}
        @boxes.each { |box| @original_trs[box] = box.transformation }

        # For random direction, assign random direction to each box
        if @direction == :random
          @box_directions = {}
          @boxes.each do |box|
            @box_directions[box] = [:forward, :backward].sample
          end
        end

        # States: :animating, :waiting, :resetting, :done
        @state = :animating
        @wait_frames = 0
        @wait_duration = 60  # 1 second at 60fps
        precalculate_transformations
      end

      # Pre-calculate ALL transformations for ALL frames to maximize performance
      def precalculate_transformations
        # Pre-calculate transformations for each box at each frame
        @transformations = []

        @duration.times do |frame|
          frame_transforms = []

          @boxes.each do |box|
            base_tr = box.transformation
            axis    = base_tr.zaxis  # Move along each object's local Z axis

            # Determine direction for this box
            box_direction = if @direction == :random
                             @box_directions[box]
                           else
                             @direction
                           end

            # Apply direction multiplier
            actual_distance = box_direction == :backward ? -@distance : @distance

            # Calculate distance for this frame
            if @easing_type && Easing.respond_to?(@easing_type)
              distance = Easing.send(@easing_type, frame, 0, actual_distance, @duration)
            else
              # Linear movement (default)
              t = frame.to_f / @duration
              distance = actual_distance * t
            end

            # Create movement vector along Z axis
            move_vec = axis.clone
            move_vec.length = distance

            # Calculate final transformation
            tr_move = Geom::Transformation.translation(move_vec)
            final_tr = tr_move * base_tr

            frame_transforms << final_tr
          end

          @transformations << frame_transforms
        end
      end

      # Called by SketchUp for each frame
      def nextFrame(view)
        return false if @stop

        case @state
        when :animating
          return false if @frames >= @duration

          # Get pre-calculated transformations for this frame
          frame_transforms = @transformations[@frames]

          # Apply all transformations using move!
          @boxes.each_with_index do |box, idx|
            box.move!(frame_transforms[idx])
          end

          @frames += 1

          # Switch to waiting state when animation completes
          if @frames >= @duration
            @state = :waiting
            @wait_frames = 0
          end

        when :waiting
          # Wait for 1 second
          @wait_frames += 1
          if @wait_frames >= @wait_duration
            @state = :resetting
          end

        when :resetting
          # Reset all boxes to original positions
          @boxes.each do |box|
            box.move!(@original_trs[box])
          end
          @state = :done

        when :done
          return false
        end

        view.invalidate
        return true
      end
    end

  end
end
