# The cpm CLI as an image, so that ./run.sh needs Docker and nothing else on
# the host. run.sh builds it and runs `cpm list`, `cpm validate` and
# `cpm aggregate` from it with the repository mounted at /work. The context
# is the repository root:
#
#   docker build -f cmd/cpm/Dockerfile -t cpmatrix-cpm .
#
# Those three subcommands only read and write files in the repository, and
# the image is the binary on a distroless base. It has no git (`cpm
# affected`) and no go, cargo or bundle (`cpm pins set`, `cpm pins latest
# -apply`); for those, `go run ./cmd/cpm` on a host that has them.
#
# The build stage starts exactly as docker/go.Dockerfile does, instruction
# for instruction up to `go mod download` (its header explains GOTOOLCHAIN),
# so those layers are built once and shared with the sink and driver images.
# Keep the two in step. The golang tag is checked against go.mod by
# scripts/check-toolchains.sh and bumped by Dependabot
# (.github/dependabot.yml), as that one is.
FROM golang:1.27 AS build
ENV GOTOOLCHAIN=auto
WORKDIR /src
# The root module `replace`s the stubs module at ./gen, so its manifest must
# be in place before the download.
COPY go.mod go.sum ./
COPY gen/go.mod gen/go.sum ./gen/
RUN go mod download
# cpm imports internal/ and nothing from gen.
COPY cmd/cpm ./cmd/cpm
COPY internal ./internal
RUN CGO_ENABLED=0 go build -o /out/cpm ./cmd/cpm

FROM gcr.io/distroless/static-debian12
COPY --from=build /out/cpm /cpm
WORKDIR /work
ENTRYPOINT ["/cpm"]
