# --- ClojureCLR builder ---
# The fork's releases publish only net462 DLLs (for the Unity editor), no
# runnable net6+ Clojure.Main, so compile it from the pinned tag's source.
FROM mcr.microsoft.com/dotnet/sdk:6.0 AS clojureclr-builder
ARG CLOJURE_CLR_TAG=clojure-1.11.0-flybot2
ADD https://github.com/flybot-sg/clojure-clr/archive/refs/tags/${CLOJURE_CLR_TAG}.tar.gz /tmp/clojure-clr.tar.gz
RUN mkdir /clojure-clr-src && \
    tar -xzf /tmp/clojure-clr.tar.gz -C /clojure-clr-src --strip-components=1 && \
    dotnet publish /clojure-clr-src/Clojure/Clojure.Main/Clojure.Main.csproj \
      -f net6.0 -c Release -o /clojure-clr-out --nologo -v q

FROM debian:bookworm-slim

LABEL org.opencontainers.image.source="https://github.com/flybot-sg/ci-clj-clr"
LABEL org.opencontainers.image.description="CI build image with JVM Clojure, Babashka, Mono, Nostrand (MAGIC), and ClojureCLR (cljr) for running tests on JVM and CLR"
LABEL org.opencontainers.image.licenses="MIT"

# --- System packages + Temurin JDK 21 ---
# mono-devel hosts Nostrand (net471 .NET Framework target). mono-devel
# (not mono-runtime) is required because Nostrand's net471 assemblies
# reference netstandard 2.0 facade assemblies, which only mono-devel ships.
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      ca-certificates curl git gpg openssh-client rlwrap unzip \
      mono-devel && \
    curl -fsSL https://packages.adoptium.net/artifactory/api/gpg/key/public \
      | gpg --dearmor -o /usr/share/keyrings/adoptium.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb bookworm main" \
      > /etc/apt/sources.list.d/adoptium.list && \
    apt-get update && \
    apt-get install -y --no-install-recommends temurin-21-jdk && \
    java -version && \
    rm -rf /var/lib/apt/lists/*

# --- Clojure CLI ---
RUN curl -fsSL https://github.com/clojure/brew-install/releases/latest/download/linux-install.sh \
      -o /tmp/linux-install.sh && \
    chmod +x /tmp/linux-install.sh && \
    /tmp/linux-install.sh && \
    rm -f /tmp/linux-install.sh && \
    clojure -version

# --- Babashka ---
ARG BB_VERSION=1.12.216
RUN ARCH=$(dpkg --print-architecture) && \
    case ${ARCH} in \
      amd64) BB_ARCH="amd64" ;; \
      arm64) BB_ARCH="aarch64" ;; \
      *) echo "Unsupported architecture: ${ARCH}" && exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/babashka/babashka/releases/download/v${BB_VERSION}/babashka-${BB_VERSION}-linux-${BB_ARCH}-static.tar.gz" \
      -o /tmp/babashka.tar.gz && \
    tar -zxf /tmp/babashka.tar.gz -C /usr/local/bin bb && \
    rm -f /tmp/babashka.tar.gz && \
    bb --version

# --- Node.js 24 (for shadow-cljs support in dependent projects) ---
RUN curl -fsSL https://deb.nodesource.com/setup_24.x -o /tmp/nodesource-setup.sh && \
    bash /tmp/nodesource-setup.sh && \
    rm -f /tmp/nodesource-setup.sh && \
    apt-get install -y --no-install-recommends nodejs && \
    npm cache clean --force && \
    rm -rf /var/lib/apt/lists/* && \
    node --version && npm --version

# --- Nostrand (MAGIC task runner / dependency manager) ---
# Installed from the flybot-sg/magic release tarball.
ARG MAGIC_VERSION=v0.12.0
RUN curl -fsSL "https://raw.githubusercontent.com/flybot-sg/magic/main/install/nos.sh" \
      | MAGIC_VERSION="${MAGIC_VERSION}" \
        INSTALL_DIR=/opt/nostrand \
        INSTALL_LINK=/usr/local/bin/nos \
        bash

# --- .NET SDK (hosts the ClojureCLR dotnet tools) ---
# dotnet-install.sh handles both amd64 and arm64 (the Microsoft apt repo
# does not ship arm64 .NET packages for Debian).
ARG DOTNET_CHANNEL=8.0
ENV DOTNET_ROOT=/usr/share/dotnet \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1 \
    NUGET_XMLDOC_MODE=skip
RUN apt-get update && \
    apt-get install -y --no-install-recommends libicu72 && \
    rm -rf /var/lib/apt/lists/* && \
    curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh && \
    bash /tmp/dotnet-install.sh --channel "${DOTNET_CHANNEL}" --install-dir "${DOTNET_ROOT}" && \
    rm -f /tmp/dotnet-install.sh && \
    ln -s "${DOTNET_ROOT}/dotnet" /usr/local/bin/dotnet && \
    dotnet --info

# --- ClojureCLR (cljr) ---
# Why the fork and not NuGet: see "Test lanes" in the README.
ARG CLOJURE_CLJR_VERSION=0.1.0-alpha11
ENV DOTNET_TOOLS=/usr/local/dotnet-tools
ENV PATH="${DOTNET_TOOLS}:${PATH}"
# The fork build targets net6.0 (EOL); roll forward to the installed .NET 8
# runtime instead of shipping a second, unsupported runtime.
ENV DOTNET_ROLL_FORWARD=Major
COPY --from=clojureclr-builder /clojure-clr-out /opt/clojure-clr
# The wrapper must be bash: the cljr driver passes the basis to its exec
# subprocess via a `clojure.basis` env var, and dash (/bin/sh) strips env
# vars whose names are not valid shell identifiers.
RUN printf '#!/bin/bash\nexec dotnet /opt/clojure-clr/Clojure.Main.dll "$@"\n' > /usr/local/bin/Clojure.Main && \
    chmod +x /usr/local/bin/Clojure.Main && \
    dotnet tool install --tool-path "${DOTNET_TOOLS}" Clojure.Cljr --version "${CLOJURE_CLJR_VERSION}" && \
    rm -rf /root/.nuget/packages && \
    Clojure.Main -e '(println "ClojureCLR" (clojure-version))'

# --- SSH config for CI jobs that clone private deps via SSH_PRIVATE_KEY ---
COPY .ssh/config /root/.ssh/config
RUN chmod 700 /root/.ssh && \
    chmod 644 /root/.ssh/config

COPY entry-point.sh /entry-point.sh
RUN chmod +x /entry-point.sh

ENTRYPOINT ["/entry-point.sh"]
CMD ["/bin/bash"]
