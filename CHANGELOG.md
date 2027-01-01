# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

- The RBS signatures accept a `TypeSafe::Image` as the instructions of a question, as the code does.
- Removed `TypeSafe::RequestOptions::KEYS`, which nothing used.
- `TypeSafe::Questions::Question.new` no longer takes the type as its first argument. `Noul`, `Choice`,
  `Score` and `Box` are built as before.

## [0.3.0] - 2026-12-30

Catches up with the TypeSafe documentation and the official SDKs as of Jev 1.16.

- `NaN` and infinite floats are sent as the strings `"NaN"`, `"Infinity"` and `"-Infinity"`, like the
  official SDKs, instead of raising `TypeSafe::ValidationError`.
- `TypeSafe::APIError#message` shows the message the API sends under `detail`, and validation errors
  read as `state: Field required`, instead of raw JSON.
- `log_level` and `TYPESAFE_LOG_LEVEL` accept `warning` and `off`, like the official SDKs.
- Debug logs also redact `api-key`, `Cookie` and `Set-Cookie` headers, and any header whose name
  contains `token` or `secret`.
- `compression: :gzip` option on the client to compress JSON request bodies of 1 KiB and more. Off by
  default.
- The README and examples follow Jev 1.16: box questions run on the default model, and
  `jev-1.16.0` is the version to pin.

## [0.2.0] - 2026-10-18

Support for Jev 1.14's experimental image input.

- `TypeSafe::Image` from bytes, a file path, or base64 text. Place images in state, instructions or
  criteria; they are uploaded as multipart assets. Images written into text go in `assets:`.
- `box` questions and `TypeSafe::Responses::BoxAnswer` with `box` coordinates (`response.boxes`).
- `danger_zone:` option on the client and per call to turn on `:images` and `:long_context`.
- `TypeSafe::PayloadTooLargeError` (413) and `TypeSafe::UnsupportedMediaTypeError` (415).

## [0.1.0] - 2026-09-19

Initial release.

- `TypeSafe::Client#system_one` and `client.models.list` for the System One API.
- `TypeSafe::Noul`, `Choice` and `Score` questions with typed answers.
- Configuration from options or `TYPESAFE_*` environment variables.
- Retries with backoff and `Retry-After`, keep-alive connections, logging and instrumentation hooks.
- RBS signatures.

[Unreleased]: https://github.com/hnegishi/typesafe-ai-ruby/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/hnegishi/typesafe-ai-ruby/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/hnegishi/typesafe-ai-ruby/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/hnegishi/typesafe-ai-ruby/releases/tag/v0.1.0
