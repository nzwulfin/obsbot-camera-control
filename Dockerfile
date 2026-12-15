FROM fedora:44 AS builder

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

# Set working directory
WORKDIR /src

# Copy source code
COPY . .

# Build with placeholder RPATH (will be fixed post-install)
RUN mkdir -p build && cd build && \
    cmake .. \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_SKIP_BUILD_RPATH=OFF \
        -DCMAKE_BUILD_WITH_INSTALL_RPATH=OFF \
        -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=OFF && \
    make -j$(nproc)

# Export stage - minimal artifact extraction  
FROM scratch AS export
COPY --from=builder /src/bin/obsbot-gui /obsbot-gui
COPY --from=builder /src/bin/obsbot-cli /obsbot-cli  
COPY --from=builder /src/sdk/lib/libdev.so.1.0.0 /libdev.so.1.0.0
