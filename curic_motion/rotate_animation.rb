module CURIC
  module Motion

    class RotateAnimation
      attr_accessor :easing_type, :stop

      # Initialize animation with given boxes
      def initialize(boxes, duration: 60, turns: 1.0, easing: :ease_in_quad)
        @model  = Sketchup.active_model
        @view   = @model.active_view
        @boxes  = boxes
        @frames = 0
        @stop   = false

        @duration = duration.to_i
        @turns    = turns.to_f
        @easing_type = easing

        # Save original transformations for reset
        @original_trs = {}
        @boxes.each { |box| @original_trs[box] = box.transformation }

        # States: :animating, :waiting, :resetting, :done
        @state = :animating
        @wait_frames = 0
        @wait_duration = 60  # 1 second at 60fps        # Pre-calculate all transformations for all frames and all boxes
        precalculate_transformations
      end

      # Pre-calculate ALL transformations for ALL frames to maximize performance
      def precalculate_transformations
        max_angle = 360.0 * @turns

        # Calculate angles for all frames first
        angles = []
        @duration.times do |frame|
          if @easing_type && Easing.respond_to?(@easing_type)
            angle_deg = Easing.send(@easing_type, frame, 0, max_angle, @duration)
          else
            # Linear/uniform rotation (default)
            t = frame.to_f / @duration
            angle_deg = max_angle * t
          end
          angles << angle_deg.degrees
        end

        # Pre-calculate transformations for each box at each frame
        @transformations = []

        @duration.times do |frame|
          angle_rad = angles[frame]
          frame_transforms = []

          @boxes.each do |box|
            base_tr = box.transformation
            bounds  = box.bounds
            center  = bounds.center
            axis    = base_tr.zaxis

            # Calculate final transformation
            tr_rot = Geom::Transformation.rotation(center, axis, angle_rad)
            final_tr = tr_rot * base_tr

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
