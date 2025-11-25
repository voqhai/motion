module CURIC
  class << self
    attr_accessor :tools_command, :plugins_command
  end
  @tools_command ||= UI.menu('Tools').add_submenu('Curic')

  module Motion
    Sketchup.require "#{PATH}/easing"
    Sketchup.require "#{PATH}/text_pillar"
    Sketchup.require "#{PATH}/rotate_animation"
    Sketchup.require "#{PATH}/move_animation"

    # Run animation on selected objects or all objects in model
    # type: :rotate or :move
    def self.run(type = :rotate)
      model = Sketchup.active_model
      view  = model.active_view
      sel   = model.selection

      # Get groups and component instances
      boxes = sel.grep(Sketchup::Group) + sel.grep(Sketchup::ComponentInstance)
      boxes = model.entities.to_a.grep(Sketchup::Group) + model.entities.to_a.grep(Sketchup::ComponentInstance) if boxes.empty?

      if boxes.empty?
        UI.messagebox('Please select some objects (groups or components) or have objects in the model.')
        return
      end

      # Create animation based on type
      animation = case type
                  when :move
                    MoveAnimation.new(boxes, duration: 1500, distance: 10000.mm, direction: :random)
                  else
                    RotateAnimation.new(boxes, duration: 1000, turns: 2.0)
                  end

      model.selection.clear
      view.animation = animation

      animation
    end

    unless file_loaded?(__FILE__)
      subtools = CURIC.tools_command.add_submenu(PLUGIN_ID)

      # Command
      cmd = UI::Command.new('Run Motion') { run }
      subtools.add_item(cmd)
      file_loaded(__FILE__)
    end
  end
end
