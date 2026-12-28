# Keep PostgreSQL 17 and its Debian ABI/data layout. Rebuild only gosu's stale Go runtime.
FROM golang:1.27.5-alpine3.24@sha256:73ccbb50bd7aee45389a12248d61e76f144a841429551fd6208201b535b09868 AS tools
RUN apk upgrade --no-cache
ENV CGO_ENABLED=0 GOTOOLCHAIN=local
WORKDIR /src
# Official gosu 1.20 source at a verified commit, archive and module checksums.
ADD --checksum=sha256:2b70da8a5480fafedc16bb1fc91b572f064d03df736cbd91a616af2f1b66ab51 https://github.com/tianon/gosu/archive/29b939aa5bd4dc588af765b8248f6e39150d2565.tar.gz /tmp/gosu.tar.gz
RUN tar -xzf /tmp/gosu.tar.gz --strip-components=1 -C /src \
  && rm /tmp/gosu.tar.gz \
  && go mod download \
  && go mod verify \
  && go build -mod=readonly -trimpath -buildvcs=false -ldflags='-d -w' -o /out/gosu . \
  && /out/gosu --version \
  && /out/gosu nobody id \
  && go version -m /out/gosu

FROM postgres:17@sha256:00bac32e99d4924150fa2a55aa5ae7ef0cea493b04f9484af55219ca20152a57
COPY --from=tools --chmod=0755 /out/gosu /usr/local/bin/gosu
RUN gosu --version && gosu nobody id
