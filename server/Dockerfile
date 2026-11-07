FROM ghcr.io/cirruslabs/flutter:stable AS flutter-builder
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY assets/ ./assets/
COPY lib/ ./lib/
COPY web/ ./web/
RUN flutter build web --release

FROM golang:1.27.3-alpine AS go-builder
WORKDIR /build
COPY server/go.mod server/go.sum ./
RUN go mod download
COPY server/main.go ./
COPY --from=flutter-builder /app/build/web ./web
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /sensus-sync .

FROM scratch
COPY --from=go-builder /sensus-sync /sensus-sync
ENTRYPOINT ["/sensus-sync"]
