FROM golang:1.15 AS builder

# Set the working directory inside the container
WORKDIR /app

# Copy go mod and sum files
COPY go.mod ./
COPY go.sum ./

# Download all dependencies. Dependencies will be cached if the go.mod and go.sum files are not changed
RUN go mod download

# Copy the source code into the container
COPY . .

# Build the Go app
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o gogoat .

# Start a new stage from scratch for the runtime
FROM alpine:latest  

# Set the working directory
WORKDIR /app

# Add ca-certificates in case your application makes external HTTPS requests
# and create an unprivileged user to run the application
RUN apk --no-cache add ca-certificates \
    && addgroup -S -g 10001 gogoat \
    && adduser -S -u 10001 -G gogoat -h /app gogoat

# Copy the Pre-built binary file from the previous stage
COPY --from=builder --chown=10001:10001 /app/gogoat .

# Expose HTTP port (unprivileged, >1024)
EXPOSE 8080

# Run as non-root user
USER 10001:10001

# Command to run the executable
CMD ["./gogoat"]
