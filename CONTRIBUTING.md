# Contributing to Phalit

Thank you for helping to improve Phalit. This guide explains how to report problems, propose changes and run the
tests. Everyone taking part is expected to follow [the code of conduct](CODE_OF_CONDUCT.md).

## Reporting a problem

Before you open a new issue, search [the existing issues](https://github.com/chayantank/phalit/issues) in case it
is already reported. Then open an issue using one of the forms:

- **Bug report:** something does not work as described. Include:
  - your platform and Phalit version (shown under **Settings → About**);
  - the steps that cause the problem;
  - what you expected to happen and what happened instead.
- **Feature request:** something Phalit does not do yet.
- **Reading or source correction:** a yoga, reading, table or calculation that differs from the classical source
  it cites. Give the book, chapter and verse (or page) and quote what the text says.

When an example chart is needed, use made-up birth data or a well-known public event. **Do not post the birth
details of a real person, a client or yourself.**

For security problems, do not open a public issue. Follow [the security policy](SECURITY.md) instead.

## Proposing a change

1. For anything larger than a small fix, open an issue first so the approach can be agreed before you write code.
2. Fork the repository and create a branch from `main`.
3. Keep each pull request to one subject. Explain what it changes and why, and link to the issue it addresses.
4. Add or update tests for any change in behaviour.
5. Make sure the tests and `flutter analyze` pass (see below).
6. Open the pull request and fill in the template.

By submitting a contribution you agree that it is licensed under the
[GNU Affero General Public License, version 3 or later](LICENSE), the same licence as the project.

## Content: yogas, readings and tables

The files in `content/` hold every yoga, reading and reference table the app uses. `content/README.md` describes
the format and the condition language. Rules for content changes:

- **Every rule must cite a classical source:** the book and its chapter and verse, or the page for a modern book,
  in the `source` field. Rules without a source are not accepted.
- Mark rules from modern authors as `tier: secondary` and `classical: false`. Set `verified: true` only when the
  condition has been checked against the verse itself.
- Use `sensitive: true` for readings about death, longevity, widowhood, morality or family loss.
- Write the `text` in your own words, in plain and neutral modern English. Do not copy or closely paraphrase a
  published translation.
- Hindi text (`text_hi`, `name_hi`) is welcome. Set `hi_status: draft` until a second reader has reviewed it.
- Use only synthetic charts in examples and tests.

## Running the tests

Install the tools listed under "Build from source" in [the README](README.md#build-from-source), then run these
from the repository root:

```sh
cargo test --release --manifest-path engine_rs/Cargo.toml
cargo test --release --manifest-path report_rs/Cargo.toml
cd app
flutter pub get
flutter analyze
flutter test test/charts test/ui
```

Many widget tests in `app/test/` use the real Rust engine. They need the host library built first, in both
profiles (most tests load the release build, the strength views test loads the debug build):

```sh
cd app/rust
CARGO_PROFILE_RELEASE_STRIP=false cargo build --release
cargo build
```

On macOS, `CARGO_PROFILE_RELEASE_STRIP=false` keeps the release library loadable by the test runner. After that,
`flutter test` in `app/` runs the whole suite.

Golden-image tests compare screenshots with reference images. Fonts render slightly differently on each platform,
so a golden test may fail on a platform other than the one the reference images were made on. If you change a
screen on purpose, update its images with `flutter test --update-goldens <test file>` and mention it in the pull
request.

## Coding style

- Rust: format with `cargo fmt` where the file is not marked `rustfmt_skip`, and keep `cargo clippy` warnings to
  a minimum.
- Dart: follow `analysis_options.yaml`. `flutter analyze` must report no issues.
- Comments explain what the code does and why, with classical references where they apply.
- All user-facing text goes in `app/lib/l10n/app_en.arb`, with its Hindi version in `app_hi.arb`.
