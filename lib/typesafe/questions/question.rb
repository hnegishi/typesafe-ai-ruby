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

      # Subclasses name their wire type in TYPE and check their criteria in .normalize_criteria.
      def initialize(instructions: nil, criteria: nil)
        assets = []
        @type = self.class::TYPE
        @instructions = Util.deep_stringify(instructions, assets: assets) # images in instructions come first
        @criteria = self.class.normalize_criteria(criteria, assets: assets)
        @assets = assets.uniq.freeze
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
