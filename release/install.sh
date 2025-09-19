#!/bin/bash

# COS Uploader 自动安装脚本

set -e

BINARY_NAME="cos-uploader"
INSTALL_DIR="/usr/local/bin"
TEMP_DIR="/tmp/cos-uploader-install"

# 检测系统
detect_platform() {
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    ARCH=$(uname -m)

    case $OS in
        darwin)
            PLATFORM="darwin"
            ;;
        linux)
            PLATFORM="linux"
            ;;
        *)
            echo "Unsupported OS: $OS"
            exit 1
            ;;
    esac

    case $ARCH in
        x86_64)
            ARCHITECTURE="amd64"
            ;;
        arm64|aarch64)
            ARCHITECTURE="arm64"
            ;;
        *)
            echo "Unsupported architecture: $ARCH"
            exit 1
            ;;
    esac

    echo "$PLATFORM-$ARCHITECTURE"
}

# 下载并安装
install_binary() {
    local platform=$1
    local version=$2

    echo "Installing COS Uploader $version for $platform..."

    # 创建临时目录
    mkdir -p "$TEMP_DIR"
    cd "$TEMP_DIR"

    # 下载对应平台的二进制文件
    local file_url="$RELEASE_URL/packages/$BINARY_NAME-$version-$platform.tar.gz"
    local output_file="$BINARY_NAME-$version-$platform.tar.gz"

    if command -v curl &> /dev/null; then
        curl -L -o "$output_file" "$file_url"
    elif command -v wget &> /dev/null; then
        wget -O "$output_file" "$file_url"
    else
        echo "Neither curl nor wget found. Please install one of them."
        exit 1
    fi

    # 解压
    tar -xzf "$output_file"

    # 安装
    sudo mv "$BINARY_NAME-$platform" "$INSTALL_DIR/$BINARY_NAME"
    sudo chmod +x "$INSTALL_DIR/$BINARY_NAME"

    # 清理
    cd /
    rm -rf "$TEMP_DIR"

    echo "COS Uploader installed successfully!"
    echo "Run '$BINARY_NAME --help' to get started."
}

# 主函数
main() {
    echo "COS Uploader Installer"
    echo "======================"

    # 检测平台
    PLATFORM_ARCH=$(detect_platform)
    echo "Detected platform: $PLATFORM_ARCH"

    # 获取版本 (这里需要从参数或环境变量获取)
    VERSION=${1:-"latest"}

    # 检查权限
    if [ "$(id -u)" -ne 0 ]; then
        echo "This script requires sudo privileges to install to $INSTALL_DIR"
    fi

    # 安装
    install_binary "$PLATFORM_ARCH" "$VERSION"
}

main "$@"
