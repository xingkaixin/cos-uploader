#!/bin/bash

# COS Uploader 构建脚本
# 支持多平台构建和打包

set -e

BINARY_NAME="cos-uploader"
VERSION=${VERSION:-"dev"}
BUILD_TIME=$(date +"%Y%m%d_%H%M%S")
DIST_DIR="dist"
PLATFORMS=("darwin" "linux" "windows")
ARCHITECTURES=("amd64" "arm64")

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 清理函数
cleanup() {
    log_info "Cleaning up..."
    rm -rf "$DIST_DIR"
    go clean
}

# 构建函数
build_platform() {
    local platform=$1
    local arch=$2

    log_info "Building $platform/$arch..."

    # 创建平台目录
    local platform_dir="$DIST_DIR/$platform-$arch"
    mkdir -p "$platform_dir"

    local output_name="$BINARY_NAME"
    if [ "$platform" = "windows" ]; then
        output_name="$BINARY_NAME.exe"
    fi

    GOOS=$platform GOARCH=$arch go build \
        -ldflags "-X main.Version=$VERSION -X main.BuildTime=$BUILD_TIME" \
        -o "$platform_dir/$output_name" .

    if [ $? -eq 0 ]; then
        log_success "Built $platform/$arch -> $platform_dir/$output_name"
    else
        log_error "Failed to build $platform/$arch"
        exit 1
    fi
}

# 打包函数
package_platform() {
    local platform=$1
    local arch=$2

    local platform_dir="$platform-$arch"
    local binary_name="$BINARY_NAME"
    if [ "$platform" = "windows" ]; then
        binary_name="$BINARY_NAME.exe"
        local archive_name="$BINARY_NAME-$VERSION-$platform-$arch.zip"
        mkdir -p "$DIST_DIR/packages"
        cd "$DIST_DIR"
        zip -j "packages/$archive_name" "$platform_dir/$binary_name"
    else
        local archive_name="$BINARY_NAME-$VERSION-$platform-$arch.tar.gz"
        mkdir -p "$DIST_DIR/packages"
        cd "$DIST_DIR"
        tar -czf "packages/$archive_name" -C "$platform_dir" "$binary_name"
    fi

    log_success "Packaged $platform/$arch -> $archive_name"
}

# 显示帮助
show_help() {
    cat << EOF
COS Uploader Build Script

USAGE:
    $0 [COMMAND]

COMMANDS:
    build           Build for current platform only
    build-all       Build for all platforms
    package         Build and package for all platforms
    clean           Clean build artifacts
    test            Run tests
    install         Install to GOPATH
    checksums       Generate checksums for packages
    help            Show this help

ENVIRONMENT:
    VERSION         Version to build (default: dev)
    PLATFORMS       Platforms to build (default: darwin linux windows)
    ARCHITECTURES   Architectures to build (default: amd64 arm64)

EXAMPLES:
    $0 build                           # Build for current platform
    $0 build-all                       # Build for all platforms
    VERSION=1.0.0 $0 package           # Build and package version 1.0.0
    $0 clean                           # Clean build artifacts
EOF
}

# 主函数
main() {
    local command=${1:-"build"}

    # 创建目录
    mkdir -p "$DIST_DIR/packages"

    case $command in
        "build")
            log_info "Building for current platform..."
            go build -ldflags "-X main.Version=$VERSION -X main.BuildTime=$BUILD_TIME" -o "$BINARY_NAME" .
            log_success "Built $BINARY_NAME"
            ;;

        "build-all")
            log_info "Building for all platforms..."
            for platform in "${PLATFORMS[@]}"; do
                for arch in "${ARCHITECTURES[@]}"; do
                    build_platform "$platform" "$arch"
                done
            done
            log_success "All platforms built successfully"
            ;;

        "package")
            log_info "Building and packaging for all platforms..."
            # 先构建所有平台
            for platform in "${PLATFORMS[@]}"; do
                for arch in "${ARCHITECTURES[@]}"; do
                    build_platform "$platform" "$arch"
                done
            done

            # 然后打包（在同一个目录上下文中）
            for platform in "${PLATFORMS[@]}"; do
                for arch in "${ARCHITECTURES[@]}"; do
                    local platform_dir="$platform-$arch"
                    local binary_name="$BINARY_NAME"
                    if [ "$platform" = "windows" ]; then
                        binary_name="$BINARY_NAME.exe"
                        local archive_name="$BINARY_NAME-$VERSION-$platform-$arch.zip"
                        mkdir -p "$DIST_DIR/packages"
                        cd "$DIST_DIR"
                        zip -j "packages/$archive_name" "$platform_dir/$binary_name"
                        cd ..
                    else
                        local archive_name="$BINARY_NAME-$VERSION-$platform-$arch.tar.gz"
                        mkdir -p "$DIST_DIR/packages"
                        cd "$DIST_DIR"
                        tar -czf "packages/$archive_name" -C "$platform_dir" "$binary_name"
                        cd ..
                    fi
                    log_success "Packaged $platform/$arch -> $archive_name"
                done
            done
            log_success "All packages created successfully in $DIST_DIR/packages/"
            ;;

        "clean")
            cleanup
            log_success "Cleaned up"
            ;;

        "test")
            log_info "Running tests..."
            go test -v ./...
            log_success "Tests passed"
            ;;

        "install")
            log_info "Installing to GOPATH..."
            go install -ldflags "-X main.Version=$VERSION -X main.BuildTime=$BUILD_TIME" .
            log_success "Installed successfully"
            ;;

        "checksums")
            if [ ! -d "$DIST_DIR/packages" ]; then
                log_error "No packages found. Run 'package' first."
                exit 1
            fi

            log_info "Generating checksums..."
            cd "$DIST_DIR/packages"
            sha256sum *.tar.gz *.zip > "$BINARY_NAME-$VERSION-checksums.txt"
            log_success "Checksums generated: $BINARY_NAME-$VERSION-checksums.txt"
            ;;

        "help")
            show_help
            ;;

        *)
            log_error "Unknown command: $command"
            show_help
            exit 1
            ;;
    esac
}

# 检查依赖
check_dependencies() {
    if ! command -v go &> /dev/null; then
        log_error "Go is not installed or not in PATH"
        exit 1
    fi

    # 检查特定平台工具
    if [ "$1" = "package" ]; then
        if ! command -v zip &> /dev/null; then
            log_warning "zip not found, Windows packaging will fail"
        fi
        if ! command -v tar &> /dev/null; then
            log_warning "tar not found, Unix packaging will fail"
        fi
    fi
}

# 运行主函数
check_dependencies "$command"
main "$@"