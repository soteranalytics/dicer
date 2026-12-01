# The deploy JAR is the same on every platform, so it's built once on the build platform.
FROM --platform=$BUILDPLATFORM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS builder

# rules_scala compiles a C++ launcher.
RUN apt-get update && \
  apt-get install -y --no-install-recommends ca-certificates curl g++ unzip && \
  rm -rf /var/lib/apt/lists/*

# Bazelisk runs the Bazel version in .bazelversion.
ARG BUILDARCH
ARG BAZELISK_VERSION=v1.30.0
RUN case "$BUILDARCH" in \
    amd64) sha256=a248ae2b2b62b5baebb748f6fba7203bff1a27e5d01b55399a8406744cb539e8 ;; \
    arm64) sha256=b2bcc040c213b44586b121bda6d983c35df121b917c3a7a66fb16f2fa0df1a4f ;; \
    *) echo "no Bazelisk checksum for $BUILDARCH" >&2 && exit 1 ;; \
  esac && \
  curl -fsSL -o /usr/local/bin/bazel \
    "https://github.com/bazelbuild/bazelisk/releases/download/$BAZELISK_VERSION/bazelisk-linux-$BUILDARCH" && \
  echo "$sha256  /usr/local/bin/bazel" | sha256sum -c - && \
  chmod +x /usr/local/bin/bazel

RUN useradd --create-home --uid 1000 builder
USER builder
# IPv6 loopback doesn't pass traffic in a docker-container BuildKit builder's sandbox, so the Bazel
# client can't reach a server that listens on [::1].
RUN echo 'startup --host_jvm_args=-Djava.net.preferIPv4Stack=true' > /home/builder/.bazelrc
WORKDIR /home/builder/dicer
COPY --chown=builder:builder . .

# Bazel's output base lives in the cache mount, so the JAR is unpacked in the same step.
RUN --mount=type=cache,target=/home/builder/.cache,uid=1000,gid=1000,sharing=locked \
  bazel build //dicer/demo:assigner_main_deploy.jar && \
  mkdir -p /home/builder/app/lib && \
  unzip -q bazel-bin/dicer/demo/assigner_main_deploy.jar -d /home/builder/app/lib && \
  bazel shutdown

# Dicer's own classes and resources go in a layer above the third-party ones, which change rarely.
WORKDIR /home/builder/app/lib
RUN mkdir -p ../classes/com && \
  mv com/databricks ../classes/com/ && \
  mv dicer caching log4j2.xml build-data.properties target.proto config_scope_specification.proto \
    ../classes/

# JDK 17 matches .bazelrc. log4j2.xml writes service.log to the working directory, /home/nonroot.
FROM gcr.io/distroless/java17-debian12:nonroot@sha256:06484c2a9dcc9070aeafbc0fe752cb9f73bc0cea5c311f6a516e9010061998ad
COPY --from=builder /home/builder/app/lib /app/lib
COPY --from=builder /home/builder/app/classes /app/classes
# The Assigner gRPC port and the info service port.
EXPOSE 24500 7777
ENTRYPOINT ["/usr/bin/java", "-cp", "/app/classes:/app/lib", "com.databricks.dicer.assigner.AssignerMain"]
