# curic_motion/text_pillar.rb

module CURIC
  module Motion
    module TextPillar
      TEXT_PHRASES = [
        "Curic",
        "Curic Studio",
        "Black Friday",
        "Cyber Monday",
        "Big Sale",
        "Discount",
        "Limited Time Offer",
        "Special Offer",
        "Exclusive Deal",
        "Best Price",
        "Hot Deal",
        "Flash Sale",
        "Deal of the Year",
        "Year-End Sale",
        "Holiday Sale",
        "Sale 50%",
        "50% OFF",
        "SketchUp",
        "SketchUp Extensions",
        "Extensions",
        "Plugins",
        "Curic Tools",
        "Curic BoxView",
        "Curic MiniMap",
        "Curic InstaView",
        "Curic Measure++",
        "Curic Line++",
        "Curic Face Array",
        "Curic toCAD",
        "Curic fromCAD",
        "OrbitAnchor",
        "Curic Section",
        "Curic DIO 2",
        "Curic Make2D",
        "Curic Single-Line Text",
        "Curic Pie Menu",
        "Curic Birdcage",
        "Curic True Isolate",
        "Curic Gesture",
        "Curic Hidden",
        "Curic Extend",
        "Curic Stretch",
        "Curic OI",
        "Curic Scale++",
        "Curic Design Option",
        "Curic Section View",
        "Curic Deep Properties",
        "Curic Focus",
        "Curic Teleport"
      ].freeze

      # Create many random pillars inside a stage rectangle with twisted/crossed orientation
      # Perfect for creating dynamic text displays for promotional videos
      def self.create_random_stage(count: 12,
                                   stage_center: Geom::Point3d.new(0, 0, 0),
                                   stage_size: [4000.mm, 4000.mm],
                                   min_height: 1200.mm,
                                   max_height: 2600.mm,
                                   min_size_xy: 300.mm,
                                   max_size_xy: 700.mm,
                                   tilt_angle: 75.0,
                                   dup_text: 1)
        model = Sketchup.active_model
        model.start_operation('Curic Motion: Create Stage', true)

        stage_w, stage_d = stage_size
        created = []

        count.times do |i|
          # Random base size and segment count
          base_size = rand(min_size_xy..max_size_xy)
          segment_count = rand(3..5)
          segment_length = rand(min_height..max_height)

          chain_pillars = []

          # Choose direction and tilt angle for the entire chain
          direction_angle = rand(0.0..360.0).degrees
          tilt_axis = Geom::Vector3d.new(
            Math.cos(direction_angle),
            Math.sin(direction_angle),
            0
          )
          tilt_amount = rand((tilt_angle - 10)..(tilt_angle + 10)).degrees

          # Starting position for the chain
          start_x = stage_center.x + rand(-stage_w / 2.0..stage_w / 2.0)
          start_y = stage_center.y + rand(-stage_d / 2.0..stage_d / 2.0)
          start_z = stage_center.z + segment_length / 2.0

          segment_count.times do |seg_idx|
            # Create random text for each pillar
            texts = []
            4.times { texts << TEXT_PHRASES.sample }

            # Duplicate text if requested
            if dup_text > 1
              texts = texts.map { |t| ([t] * dup_text).join(' - ') }
            end

            # Create pillar at origin
            temp_origin = Geom::Point3d.new(0, 0, 0)
            pillar = create_pillar(
              texts,
              origin: temp_origin,
              size: [base_size, base_size, segment_length],
              margin: 50.mm,
              font: 'Arial',
              letter_height: 250.mm
            )

            center = pillar.bounds.center

            # Apply tilt transformation
            tr_tilt = Geom::Transformation.rotation(center, tilt_axis, tilt_amount)
            pillar.transform!(tr_tilt)

            # Calculate offset along tilt direction to connect pillars
            offset_distance = seg_idx * segment_length * Math.cos(tilt_amount)
            offset_vec = tilt_axis.clone
            offset_vec.length = offset_distance

            # Position for this segment
            seg_pos = Geom::Point3d.new(
              start_x + offset_vec.x,
              start_y + offset_vec.y,
              start_z + offset_vec.z - seg_idx * segment_length * Math.sin(tilt_amount)
            )

            # Move to position
            center = pillar.bounds.center
            tr_move = Geom::Transformation.translation(center.vector_to(seg_pos))
            pillar.transform!(tr_move)

            # Apply slight twist to each segment
            center = pillar.bounds.center
            twist = (seg_idx * 10.0 + rand(-15.0..15.0)).degrees
            tr_twist = Geom::Transformation.rotation(center, Z_AXIS, twist)
            pillar.transform!(tr_twist)

            created << pillar
            chain_pillars << pillar
          end
        end

        model.commit_operation
        created
      end


      # Create a pillar (box) with 3D text on its four side faces
      def self.create_pillar(texts,
                             origin: Geom::Point3d.new(0, 0, 0),
                             size: [500.mm, 500.mm, 3000.mm],
                             margin: 50.mm,
                             font: 'Arial',
                             letter_height: 200.mm)
        model    = Sketchup.active_model
        ents     = model.active_entities
        layers   = model.layers
        materials = model.materials

        # Create layers
        pillar_edge_layer = layers['Pillar_Edge'] || layers.add('Pillar_Edge')
        pillar_face_layer = layers['Pillar_Face'] || layers.add('Pillar_Face')
        text_edge_layer = layers['Text_Edge'] || layers.add('Text_Edge')
        text_face_layer = layers['Text_Face'] || layers.add('Text_Face')

        # Create materials
        black_material = materials['Pillar_Black'] || materials.add('Pillar_Black')
        black_material.color = Sketchup::Color.new(0, 0, 0)

        red_material = materials['Text_Red'] || materials.add('Text_Red')
        red_material.color = Sketchup::Color.new(255, 0, 0)

        pillar   = ents.add_group
        w, d, h  = size

        # Create base face at origin
        p0 = origin
        p1 = origin.offset(X_AXIS, w)
        p2 = p1.offset(Y_AXIS, d)
        p3 = origin.offset(Y_AXIS, d)

        base = pillar.entities.add_face(p0, p1, p2, p3)
        base.reverse! unless base.normal.samedirection?(Z_AXIS)

        # Extrude to height
        base.pushpull(h)

        # Apply layers and materials to pillar
        pillar.entities.grep(Sketchup::Edge).each { |e| e.layer = pillar_edge_layer }
        pillar.entities.grep(Sketchup::Face).each do |f|
          f.layer = pillar_face_layer
          f.material = black_material
        end

        # Collect four side faces (vertical)
        side_faces = pillar.entities.grep(Sketchup::Face).select do |f|
          n = f.normal
          n.parallel?(X_AXIS) || n.parallel?(Y_AXIS)
        end

        side_faces = side_faces.first(4)
        return pillar if side_faces.empty?

        # Add text on each side face
        side_faces.each_with_index do |face, index|
          text = texts[index % texts.length]
          add_text_on_face(pillar,
                          face,
                          text,
                          margin: margin,
                          font: font,
                          letter_height: letter_height,
                          text_edge_layer: text_edge_layer,
                          text_face_layer: text_face_layer,
                          text_material: red_material)
        end

        pillar
      end

      # Add a 3D text group on a given face, scaled to fit.
      def self.add_text_on_face(pillar,
                                face,
                                string,
                                margin: 50.mm,
                                font: 'Arial',
                                letter_height: 200.mm,
                                text_edge_layer: nil,
                                text_face_layer: nil,
                                text_material: nil)
        return if string.to_s.strip.empty?

        ents = pillar.entities

        text_group = ents.add_group
        ok = text_group.entities.add_3d_text(
          string,
          TextAlignCenter,
          font,
          true,
          false,
          letter_height,
          0,
          0.0,
          true,
          0.0
        )
        return unless ok

        # Compute text bounds in local coordinates
        tb      = text_group.bounds
        text_w  = tb.width
        text_h  = tb.height

        # Compute available rectangle on face from vertices
        vertices = face.vertices.map(&:position)

        # Calculate edge lengths to determine face dimensions
        edge1_length = vertices[0].distance(vertices[1])
        edge2_length = vertices[1].distance(vertices[2])

        # Determine which edge is horizontal and which is vertical
        edge1_vec = vertices[1] - vertices[0]
        edge2_vec = vertices[2] - vertices[1]

        # The edge more aligned with Z is vertical, the other is horizontal
        if edge1_vec.z.abs > edge2_vec.z.abs
          face_height = edge1_length
          face_width = edge2_length
        else
          face_width = edge1_length
          face_height = edge2_length
        end

        avail_w = face_height - margin * 2
        avail_h = face_width - margin * 2

        sx = avail_w / text_w
        sy = avail_h / text_h

        scale = [sx, sy].min
        scale = 0.001 if scale <= 0

        n = face.normal
        face_center = Geom::Point3d.new(
          vertices.map(&:x).sum / vertices.length,
          vertices.map(&:y).sum / vertices.length,
          vertices.map(&:z).sum / vertices.length
        )
        text_center = tb.center

        # Transform text to face: scale, rotate, and position
        tr_scale = Geom::Transformation.scaling(text_center, scale)
        text_group.transform!(tr_scale)

        tb = text_group.bounds
        text_center = tb.center

        vec_to_origin = Geom::Vector3d.new(-text_center.x, -text_center.y, -text_center.z)
        tr_to_origin = Geom::Transformation.translation(vec_to_origin)
        text_group.transform!(tr_to_origin)

        # Create coordinate system: text rotates to stand vertically on face
        xaxis = Z_AXIS.clone
        yaxis = n * Z_AXIS
        yaxis.length = 1.0
        zaxis = n.clone

        offset_point = face_center.offset(n, 1.mm)
        tr_to_face = Geom::Transformation.axes(offset_point, xaxis, yaxis, zaxis)
        text_group.transform!(tr_to_face)

        # Apply layers and materials to text
        if text_edge_layer || text_face_layer || text_material
          text_group.entities.grep(Sketchup::Edge).each { |e| e.layer = text_edge_layer } if text_edge_layer
          text_group.entities.grep(Sketchup::Face).each do |f|
            f.layer = text_face_layer if text_face_layer
            if text_material
              f.material = text_material
              f.back_material = text_material
            end
          end
        end

        text_group
      end
    end
  end
end
