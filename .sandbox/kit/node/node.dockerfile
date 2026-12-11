FROM debian:trixie-slim AS build
ARG NODE_VERSION
ARG TARGETARCH
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates xz-utils libatomic1
# node links against libatomic, which the sandbox doesn't have. Ship the library with it.
RUN mkdir -p /out && dpkg -L libatomic1 | grep '\.so' | xargs cp -a --parents -t /out
RUN case "$TARGETARCH" in amd64) arch=x64 ;; arm64) arch=arm64 ;; *) exit 1 ;; esac \
    && curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${arch}.tar.xz" -o /tmp/node.tar.xz \
    && mkdir -p /out/usr/local \
    && tar -xJf /tmp/node.tar.xz -C /out/usr/local --strip-components=1

FROM scratch
COPY --from=build /out/ /
