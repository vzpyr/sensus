FROM golang:1.27.3-alpine AS builder
WORKDIR /build
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /sensus-sync .

FROM scratch
COPY --from=builder /sensus-sync /sensus-sync
ENTRYPOINT ["/sensus-sync"]
