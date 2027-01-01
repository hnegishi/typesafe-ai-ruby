# frozen_string_literal: true

module TypeSafe
  module Questions
    # Locates what its instructions describe in an image. The answer is a bounding box.
    # Box questions need an image in the request, the :images danger zone, and Jev 1.14 or
    # later. Box takes no criteria.
    #
    # For example:
    #   TypeSafe::Box.new(instructions: "the coffee mug in `photo`")
    class Box < Question
      TYPE = "box"

      def initialize(instructions: nil)
        super
      end

      def self.normalize_criteria(_criteria, **)
        nil
      end
    end
  end
end
