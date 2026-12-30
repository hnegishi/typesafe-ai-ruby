# frozen_string_literal: true

require "time"

module TypeSafe
  # Internal helpers shared across the gem. Not part of the public API.
  module Util
    RETRY_AFTER_MS_HEADER = "retry-after-ms"
    RETRY_AFTER_HEADER = "retry-after"
    NUMERIC = /\A\d+(?:\.\d+)?\z/

    module_function

    # True for nil or whitespace-only strings.
    def blank?(value)
      value.nil? || (value.respond_to?(:strip) && value.strip.empty?)
    end

    # Read an environment variable, treating blank values as unset.
    def env_value(env, name)
      value = env[name]
      blank?(value) ? nil : value.strip
    end

    # Headers with lower-cased names and string values.
    def normalize_headers(headers)
      (headers || {}).each_with_object({}) do |(name, value), result|
        result[name.to_s.downcase] = value.is_a?(Array) ? value.join(", ") : value.to_s
      end
    end

    # Convert a value into plain JSON-compatible Ruby: string keys, no symbols, finite floats.
    # JSON has no NaN or Infinity, so they become the strings "NaN", "Infinity" and "-Infinity".
    # Objects responding to as_json are converted through it. Images become their reference and
    # are appended to +assets+; without an +assets+ collector an Image raises. Anything else raises.
    def deep_stringify(value, assets: nil)
      case value
      when String, Integer, true, false, nil then value
      when Symbol then value.to_s
      when Float then value.finite? ? value : value.to_s
      when Image then image_reference(value, assets)
      when Hash, Array then stringify_container(value, assets)
      else convert_object(value, assets)
      end
    end

    def image_reference(image, assets)
      raise ValidationError, "images can only be placed in state, instructions and criteria" if assets.nil?

      assets << image
      image.reference
    end

    def stringify_container(value, assets)
      return value.map { |v| deep_stringify(v, assets: assets) } if value.is_a?(Array)

      value.each_with_object({}) { |(k, v), h| h[stringify_key(k)] = deep_stringify(v, assets: assets) }
    end

    def stringify_key(key)
      case key
      when String then key
      when Symbol, Integer, true, false then key.to_s
      else raise ValidationError, "cannot use #{key.class} as a JSON object key"
      end
    end

    def convert_object(value, assets)
      unless value.respond_to?(:as_json)
        raise ValidationError,
              "cannot encode #{value.class} as JSON; pass a String, Hash, Array, or an object responding to as_json"
      end

      converted = value.as_json
      raise ValidationError, "#{value.class}#as_json returned itself and cannot be encoded" if converted.equal?(value)

      deep_stringify(converted, assets: assets)
    end

    # Parse retry-after-ms (preferred) or Retry-After (seconds or HTTP-date) into seconds.
    def parse_retry_after(headers)
      normalized = normalize_headers(headers)
      ms = normalized[RETRY_AFTER_MS_HEADER]
      return ms.to_f / 1000.0 if ms&.match?(NUMERIC)

      raw = normalized[RETRY_AFTER_HEADER]
      return nil if raw.nil?
      return raw.to_f if raw.match?(NUMERIC)

      delta = Time.httpdate(raw) - Time.now
      delta.positive? ? delta : 0.0
    rescue ArgumentError
      nil
    end

    # A short human-readable rendering of an error body for exception messages.
    def summarize_body(body, limit: 200)
      text = case body
             when nil then ""
             when Hash then summarize_hash(body)
             when String then body.strip
             else JSON.generate(body)
             end
      text.length > limit ? "#{text[0, limit]}..." : text
    end

    def summarize_hash(body)
      extract_message(body) || JSON.generate(body["message"] || body["detail"] || body)
    end

    # The message in an error body, looked up in the same order as the official SDKs.
    def extract_message(body)
      error, message, detail = body.values_at("error", "message", "detail")
      nested_error, nested_detail = [error, detail].map { |value| value["message"] if value.is_a?(Hash) }
      [error, nested_error, message, detail, nested_detail].grep(String).first || validation_message(detail)
    end

    # Validation errors joined as "path: msg" entries, or nil when detail holds none.
    def validation_message(detail)
      entries = Array(detail).filter_map { |entry| validation_entry(entry) }
      entries.join("; ") unless entries.empty?
    end

    def validation_entry(entry)
      return unless entry.is_a?(Hash) && entry["msg"].is_a?(String)

      path = Array(entry["loc"]) - ["body"]
      path.empty? ? entry["msg"] : "#{path.join(".")}: #{entry["msg"]}"
    end

    # Normalize a danger_zone option into an Array of known Symbols.
    def danger_zones(value)
      zones = Array(value).map { |zone| zone.to_s.to_sym }.uniq
      unknown = zones - Constants::DANGER_ZONES.keys
      return zones if unknown.empty?

      raise ArgumentError,
            "unknown danger_zone #{unknown.map(&:inspect).join(", ")}; " \
            "expected #{Constants::DANGER_ZONES.keys.map(&:inspect).join(", ")}"
    end

    # The runtime identifier sent in X-TypeSafe-Runtime.
    def runtime
      "ruby/#{RUBY_VERSION} (#{RUBY_PLATFORM})"
    end
  end

  # A Hash whose string keys can also be looked up with symbols.
  class IndifferentHash < Hash
    def self.from(hash)
      new.tap { |result| hash.each { |key, value| result[key] = value } }
    end

    def [](key)
      super(convert(key))
    end

    def []=(key, value)
      super(convert(key), value)
    end

    def fetch(key, ...)
      super(convert(key), ...)
    end

    def key?(key)
      super(convert(key))
    end
    alias has_key? key?
    alias include? key?
    alias member? key?

    def dig(key, *rest)
      super(convert(key), *rest)
    end

    private

    def convert(key)
      key.is_a?(Symbol) ? key.to_s : key
    end
  end
end
