# frozen_string_literal: true

module TypeSafe
  module Questions
    # Base class for the typed questions. Instances are immutable value objects
    # that serialize to the wire format through #to_h.
    class Question
      # "noul", "choice", "score" or "box".
      attr_reader :type
      # What the model should decide.
      attr_reader :instructions
      # Type-specific rubric.
      attr_reader :criteria
      # Images placed in the instructions or criteria, sent as assets with the request.
      attr_reader :assets

      def initialize(type, instructions:, criteria:, assets: [])
        @type = type
        @assets = assets
        @instructions = instructions.nil? ? nil : Util.deep_stringify(instructions, assets: @assets)
        @criteria = criteria
        @assets.uniq!
        @assets.freeze
        freeze
      end

      # The request body fragment for this question.
      def to_h
        hash = { "type" => type }
        hash["instructions"] = instructions unless instructions.nil?
        hash["criteria"] = criteria unless criteria.nil?
        hash
      end

      def to_json(*args)
        JSON.generate(to_h, *args)
      end

      def ==(other)
        other.is_a?(Question) && to_h == other.to_h
      end
      alias eql? ==

      def hash
        to_h.hash
      end

      def inspect
        "#<#{self.class.name} #{to_h.inspect}>"
      end
    end
  end
end
