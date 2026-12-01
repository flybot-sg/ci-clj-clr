# ci-clj-clr

<div align="center">
    <a href="https://github.com/flybot-sg/ci-clj-clr/actions/workflows/build-and-push.yml"><img src="https://github.com/flybot-sg/ci-clj-clr/actions/workflows/build-and-push.yml/badge.svg" alt="Build"></a>
    <a href="https://github.com/flybot-sg/ci-clj-clr/pkgs/container/ci-clj-clr"><img src="https://img.shields.io/badge/ghcr.io-ci--clj--clr-blue" alt="GHCR"></a>
    <img src="https://img.shields.io/badge/platform-amd64%20%7C%20arm64-lightgrey" alt="Platforms">
</div>

<br>

CI build image with JVM Clojure, Babashka, Mono, [Nostrand](https://github.com/flybot-sg/magic) (MAGIC), and [ClojureCLR](https://github.com/clojure/clojure-clr) (`cljr`) for running tests on JVM and CLR.

```bash
docker pull ghcr.io/flybot-sg/ci-clj-clr:<version>
```

## Rationale

Unity developers who want to build Clojure source for mobile and console need MAGIC.

In the Unity editor they run MAGIC, which hot-reloads Clojure code on save. ClojureCLR stays available in the editor as a fallback.

Caveat: MAGIC supports Clojure 1.10, with ongoing work toward 1.11. So we forked ClojureCLR 1.11, then fixed and backported a few things so both compilers agree.

So the Unity Clojure workflow we recommend:

- The editor runs [MAGIC](https://github.com/flybot-sg/magic) for daily development, with [ClojureCLR](https://github.com/flybot-sg/clojure-clr) 1.11 as a fallback.
- IL2CPP player builds run [MAGIC](https://github.com/flybot-sg/magic). 

Our libraries also run on the JVM backend. So a lib must behave the same on all three compilers. This image carries all three, so a library's CI can test its code on each.

## What's inside

| Tool | Version | Purpose |
|------|---------|---------|
| Temurin JDK | 21 | JVM Clojure runtime |
| Clojure CLI | 1.12.6.1673 | Dependency management and REPL |
| Babashka | 1.12.216 | Task runner and scripting |
| Node.js | 24.x | shadow-cljs support |
| Mono | 6.x | Hosts Nostrand (net471 target) |
| Nostrand | v0.14.0 | [MAGIC](https://github.com/flybot-sg/magic) task runner, dep manager, and REPL |
| .NET SDK | 8.0 (LTS) | Hosts the ClojureCLR runtime and dotnet tools |
| ClojureCLR (`Clojure.Main`) | [flybot-sg/clojure-clr](https://github.com/flybot-sg/clojure-clr) `1.11.0-flybot5` | ClojureCLR runtime, the editor's fallback |
| `cljr` CLI (`Clojure.Cljr`) | 0.1.0-alpha11 | deps/CLI tooling for ClojureCLR (`cljr -X:test`) |

Each MAGIC release ships a new image. Versions are pinned by `Dockerfile` ARGs:

| ARG | Default | Pins |
|-----|---------|------|
| `MAGIC_VERSION` | `v0.14.0` | Nostrand / MAGIC release |
| `CLOJURE_CLR_VERSION` | `1.11.0-flybot5` | ClojureCLR fork; the image installs its `Clojure.Main` dotnet tool package from the matching release |
| `CLOJURE_CLJR_VERSION` | `0.1.0-alpha11` | `cljr` CLI (`Clojure.Cljr` dotnet tool) |
| `CLOJURE_CLI_VERSION` | `1.12.6.1673` | Clojure CLI (`brew-install` release) |
| `DOTNET_CHANNEL` | `8.0` | .NET SDK channel |
| `BB_VERSION` | `1.12.216` | Babashka |

## Test targets

Consumer libraries run their test suite on each target, all provided by this image:

| Target | Compiler | Command |
|------|----------|---------|
| `jvm` | JVM Clojure | `clojure -X:test` (or the lib's usual JVM runner) |
| `magic` | [MAGIC](https://github.com/flybot-sg/magic) (AOT, IL2CPP-friendly) | `nos test` |
| `cljr` | forked [ClojureCLR](https://github.com/flybot-sg/clojure-clr) 1.11 | `cljr -X:test` |
| `cljs` | ClojureScript (compiles on the JVM, runs on Node.js) | the lib's cljs runner, e.g. `clojure -M:cljs-test` |

The bundled ClojureCLR is our fork, [flybot-sg/clojure-clr](https://github.com/flybot-sg/clojure-clr), not the NuGet `1.11.0` package. Upstream develops on 1.12+ but Magic is not yet there.
The fork is 1.11 plus:

- Backports of the post-1.11 upstream work the `cljr` CLI needs to run
- Backports of other fixes David Miller shipped after 1.11
- Our own fixes, found while running ClojureCLR next to MAGIC

To set up a lib for the CLR targets (`deps-clr.edn`, test aliases), see [clr-dependency-files.md](https://github.com/flybot-sg/magic/blob/main/docs/clr-dependency-files.md) and [porting-libraries-to-magic.md](https://github.com/flybot-sg/magic/blob/main/docs/porting-libraries-to-magic.md).

Example GitLab CI jobs, one per target:

```yaml
image: ghcr.io/flybot-sg/ci-clj-clr:<version>

test-jvm:
  script: clojure -X:test

test-magic:
  script: nos test

test-cljr:
  script: cljr -X:test
```

## Usage

Use as a CI base image for projects that need both JVM and CLR test runs:

```yaml
# GitHub Actions
container:
  image: ghcr.io/flybot-sg/ci-clj-clr:<version>
```

```yaml
# GitLab CI
image: ghcr.io/flybot-sg/ci-clj-clr:<version>
```

The image supports an optional `SSH_PRIVATE_KEY` environment variable. When set, the entrypoint loads it into `ssh-agent` so CI jobs can clone private git dependencies.

## Releasing

```bash
# 1. Bump version in version.edn
# 2. Rename [Unreleased] in CHANGELOG.md to that version, dated today
# 3. Commit
# 4. Tag and push. GitHub Actions builds and pushes to GHCR
bb tag
```

## Docs

- [CONTRIBUTING.md](CONTRIBUTING.md), issues, pull requests, commits, and the local gate.
- [CHANGELOG.md](CHANGELOG.md), notable changes.
