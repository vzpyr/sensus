FROM debian:trixie-slim AS flutter-builder
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git unzip && \
    git clone --depth 1 --branch 3.50.1 https://github.com/flutter/flutter.git /flutter
ENV PATH="/flutter/bin:${PATH}"
WORKDIR /app
COPY pubspec.* ./
RUN flutter pub get
COPY . .
RUN flutter build web --release --no-tree-shake-icons

FROM golang:1.27.4-alpine AS go-builder
WORKDIR /build
COPY server/ ./
COPY --from=flutter-builder /app/build/web ./web
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /sensus-server .

FROM scratch
COPY --from=go-builder /sensus-server /sensus-server
ENTRYPOINT ["/sensus-server"]
