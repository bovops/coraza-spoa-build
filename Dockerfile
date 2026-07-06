# syntax=docker/dockerfile:1.7@sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e

ARG GO_IMAGE
FROM --platform=$BUILDPLATFORM ${GO_IMAGE} AS build

WORKDIR /src
COPY . .

RUN go mod verify
RUN go test ./...

ARG TARGETOS
ARG TARGETARCH
ARG VERSION

RUN CGO_ENABLED=0 \
    GOOS="${TARGETOS}" \
    GOARCH="${TARGETARCH}" \
    go build \
      -mod=readonly \
      -trimpath \
      -buildvcs=false \
      -ldflags="-s -w -buildid= -X main.version=${VERSION}" \
      -o /out/coraza-spoa \
      .

FROM scratch AS artifact
COPY --from=build /out/coraza-spoa /coraza-spoa
