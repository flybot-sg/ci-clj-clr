# Changelog

All notable changes to ci-clj-clr are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

An entry names the tool versions the image pins. For what a release of those
tools changed, read [MAGIC's changelog](https://github.com/flybot-sg/magic/blob/main/CHANGELOG.md)
and [the fork's](https://github.com/flybot-sg/clojure-clr/blob/main/CHANGES_FLYBOT.md).

## [Unreleased]

## [2.9.0] - 2026-12-01

### Changed

- MAGIC v0.13.0 to v0.14.0. A MAGIC Unity editor hot-reloads Clojure code on save, as ClojureCLR does.

## [2.8.0] - 2026-09-09

### Changed

- The image installs ClojureCLR from the fork's `Clojure.Main` dotnet tool package. It no longer compiles `Clojure.Main` from the tag's source. A laptop installs the same package, so it runs the same runtime as CI.
- ClojureCLR 1.11.0-flybot3 to 1.11.0-flybot5. `clojure.string/split` drops trailing empty strings, and `hash` returns the JVM's answer for a string, a map and a record.
- MAGIC v0.12.1 to v0.13.0.
- `CLOJURE_CLR_TAG` becomes `CLOJURE_CLR_VERSION`, and takes the version without the `clojure-` prefix.
- `CLOJURE_CLI_VERSION` pins the Clojure CLI. The image no longer installs whatever `latest` resolves to.
- The `image.licenses` label named MIT alone. It now names EPL-1.0, MIT and GPL-2.0 with the Classpath Exception.

### Fixed

- A `bb` task no longer downloads `clojure-tools.zip` from GitHub. `DEPS_CLJ_TOOLS_DIR` and `DEPS_CLJ_TOOLS_VERSION` point babashka's embedded deps.clj at the CLI the image installs. Before this, the first task of every job made the request, and a slow GitHub failed the job.

### Removed

- The `clojureclr-builder` stage, and the end-of-life `mcr.microsoft.com/dotnet/sdk:6.0` image it built from.
- The hand-written `/usr/local/bin/Clojure.Main` bash wrapper. `dotnet tool install` writes a native shim in its place.

## [2.7.1] - 2026-08-20

### Changed

- ClojureCLR 1.11.0-flybot2 to 1.11.0-flybot3. `sort` and `sort-by` keep equal elements in input order, `(sort > xs)` sorts descending, and strings, symbols and keywords compare by UTF-16 code unit like JVM Clojure.
- MAGIC v0.12.0 to v0.12.1.

## [2.7.0] - 2026-08-19

### Added

- ClojureCLR, as the fork [flybot-sg/clojure-clr](https://github.com/flybot-sg/clojure-clr) `1.11.0-flybot2`, and the `cljr` CLI. A library can now run its suite on ClojureCLR with `cljr -X:test`, next to `nos test` on MAGIC.

### Changed

- MAGIC v0.11.0 to v0.12.0.

## [2.6.0] - 2026-07-24

### Changed

- MAGIC v0.10.0 to v0.11.0.

## [2.5.0] - 2026-07-15

### Changed

- MAGIC v0.9.0 to v0.10.0.

## [2.4.0] - 2026-07-09

### Changed

- MAGIC v0.8.0 to v0.9.0. `nos` reads `deps-clr.edn`, and a ported library builds and tests from a `magic.edn` instead of a hand-written `dotnet.clj`.

## [2.3.0] - 2026-06-25

### Changed

- MAGIC v0.7.0 to v0.8.0.

## [2.2.0] - 2026-06-09

### Changed

- MAGIC v0.5.0 to v0.7.0.

## [2.1.0] - 2026-06-04

### Changed

- MAGIC v0.4.0 to v0.5.0.

## [2.0.0] - 2026-06-04

### Changed

- MAGIC v0.2.0 to v0.4.0. `nos` reads `deps.edn` at boot and ignores `project.edn`, so a project that still ships one resolves no CLR dependencies and fails at `require`. Port the project to `deps.edn` before moving to this image.

## [1.2.0] - 2026-05-23

### Changed

- MAGIC v0.1.0 to v0.2.0.

## [1.1.0] - 2026-05-22

### Changed

- `nos` installs from the flybot-sg/magic release tarball. The image no longer clones `nasser/nostrand` and builds it with a .NET SDK it then removes.

## [1.0.0] - 2026-03-26

### Added

- First image: Temurin JDK 21, Clojure CLI, Babashka, Node.js, Mono and Nostrand, with an entrypoint that loads `SSH_PRIVATE_KEY` into `ssh-agent`.
- A GitHub Actions workflow building amd64 and arm64, and pushing to GHCR on a `v*` tag.
- `bb tag`, which reads `version.edn` and pushes the release tag, and `bb outdated`.
