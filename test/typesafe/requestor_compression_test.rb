# frozen_string_literal: true

require File.expand_path("../test_helper", __dir__)

module TypeSafe
  class RequestorCompressionTest < Test::Unit::TestCase
    OK = { status: 200, headers: {}, body: "{}" }.freeze
    LARGE = { "state" => "支払い" * 500 }.freeze

    def build_requestor(transport, **options)
      config = Configuration.new(api_key: "k", logger: Logger.new(File::NULL), **options).resolve(env: {})
      HTTP::Requestor.new(config, transport: transport, sleeper: ->(_) {})
    end

    # Send one POST and return the request the transport received.
    def sent_request(body, assets: {}, **options)
      transport = FakeTransport.new(OK)
      build_requestor(transport, **options).post("/v1/systemone", body: body, assets: assets)
      transport.requests.first
    end

    # A body whose JSON is exactly +size+ bytes.
    def body_of(size)
      { "state" => "x" * (size - '{"state":""}'.bytesize) }
    end

    should "gzip a large JSON body" do
      request = sent_request(LARGE, compression: :gzip)
      assert_equal "gzip", request.headers["Content-Encoding"]
      assert_equal "application/json", request.headers["Content-Type"]
      assert_equal LARGE, JSON.parse(Zlib.gunzip(request.body))
    end

    should "compress from 1024 bytes up" do
      small = sent_request(body_of(1023), compression: :gzip)
      assert_equal JSON.generate(body_of(1023)), small.body
      assert_false small.headers.key?("Content-Encoding")

      large = sent_request(body_of(1024), compression: :gzip)
      assert_equal "gzip", large.headers["Content-Encoding"]
      assert_equal body_of(1024), JSON.parse(Zlib.gunzip(large.body))
    end

    should "send large bodies as plain JSON by default" do
      request = sent_request(LARGE)
      assert_equal JSON.generate(LARGE), request.body
      assert_false request.headers.key?("Content-Encoding")
    end

    should "leave multipart bodies uncompressed" do
      request = sent_request(LARGE, assets: { "photo" => png_image }, compression: :gzip)
      assert_match(%r{\Amultipart/form-data}, request.headers["Content-Type"])
      assert_false request.headers.key?("Content-Encoding")
      assert_includes request.body, LARGE["state"].b
    end

    should "send GET requests without a Content-Encoding" do
      transport = FakeTransport.new(OK)
      build_requestor(transport, compression: :gzip).get("/v1/models")
      assert_nil transport.requests.first.body
      assert_false transport.requests.first.headers.key?("Content-Encoding")
    end

    should "resend the same compressed body on retry" do
      transport = FakeTransport.new({ status: 503, headers: {}, body: "" }, OK)
      build_requestor(transport, compression: :gzip).post("/v1/systemone", body: LARGE)
      first, second = transport.requests
      assert_equal LARGE, JSON.parse(Zlib.gunzip(second.body))
      assert_equal first.body, second.body
      assert_equal "gzip", first.headers["Content-Encoding"]
      assert_equal "gzip", second.headers["Content-Encoding"]
    end

    should "log the uncompressed JSON at debug" do
      io = StringIO.new
      sent_request(LARGE, compression: :gzip, logger: Logger.new(io), log_level: :debug)
      assert_includes io.string, "body=#{JSON.generate(LARGE).inspect}"
    end

    should "be available through TypeSafe.configure" do
      transport = FakeTransport.new({ status: 200, headers: {}, body: system_one_response_fixture })
      TypeSafe.configure do |c|
        c.compression = :gzip
        c.transport = transport
      end
      TypeSafe.client.system_one(state: LARGE["state"], questions: { q: Noul.new })
      request = transport.requests.first
      assert_equal "gzip", request.headers["Content-Encoding"]
      assert_equal LARGE["state"], JSON.parse(Zlib.gunzip(request.body))["state"]
    end
  end
end
