#!/bin/bash
# test-container-build.sh - Quick test of container build process

set -e

echo "==> Testing container build process..."

# Create a minimal test Dockerfile
cat > Dockerfile.test << 'EOF'
FROM fedora:43

# Install build dependencies
RUN dnf update -y && \
    dnf install -y \
        cmake \
        gcc-c++ \
        make \
        qt6-qtbase-devel \
        qt6-qtmultimedia-devel \
        qt6-qtwayland-devel \
        pkgconf \
    && dnf clean all

# Test Qt6 components
RUN echo 'find_package(Qt6 REQUIRED COMPONENTS Widgets Multimedia MultimediaWidgets OpenGLWidgets)' > test.cmake && \
    cmake -P test.cmake && \
    echo "✓ All Qt6 components found successfully"

# Test basic compilation
RUN echo '#include <QtWidgets/QApplication>' > test.cpp && \
    echo '#include <QtMultimedia/QMediaPlayer>' >> test.cpp && \
    echo '#include <QtOpenGLWidgets/QOpenGLWidget>' >> test.cpp && \
    echo 'int main(){return 0;}' >> test.cpp && \
    g++ -fPIC $(pkg-config --cflags Qt6Widgets Qt6Multimedia Qt6OpenGLWidgets) test.cpp -o test $(pkg-config --libs Qt6Widgets Qt6Multimedia Qt6OpenGLWidgets) && \
    echo "✓ Test compilation successful"
EOF

echo "==> Running container test..."
podman build -f Dockerfile.test -t qt6-test .

echo "==> Cleaning up test files..."
rm -f Dockerfile.test

echo "✅ Container build test completed successfully!"
echo "All Qt6 packages are correctly available and compatible."