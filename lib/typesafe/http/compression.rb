# frozen_string_literal: true

module TypeSafe
  module HTTP
    # Request body compression, turned on with the compression client option.
    module Compression
      # A body under 1 KiB fits in one TCP segment, so compressing it saves no round trip and
      # only costs CPU. The official SDKs use the same threshold.
      MIN_BYTES = 1024

      # Every supported Content-Encoding and how to produce it.
      ENCODERS = { gzip: ->(body) { Zlib.gzip(body) } }.freeze

      module_function

      # Normalize a compression option into a key of ENCODERS, or nil when compression is off.
      def resolve(value)
        return nil unless value

        encoding = value.to_s.to_sym
        return encoding if ENCODERS.key?(encoding)

        raise ConfigurationError,
              "compression must be one of #{ENCODERS.keys.join(", ")}, or nil or false to turn it off, " \
              "got #{value.inspect}"
      end

      def compress(body, encoding)
        ENCODERS.fetch(encoding).call(body)
      end
    end
  end
end
