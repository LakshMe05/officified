# Use Flutter-ready Docker image
FROM cirrusci/flutter:latest

# Set working directory
WORKDIR /app

# Copy all project files into the container
COPY . .

# Get Flutter dependencies
RUN flutter pub get

# Build the Flutter web app
RUN flutter build web

# Install a basic Dart web server
RUN pub global activate dhttpd

# Expose the port the app will run on
EXPOSE 8080

# Start serving the Flutter web build
CMD ["dhttpd", "--path", "build/web", "--port", "8080"]
