#!/bin/bash

# COS Uploader 自动化打包脚本
# 创建发布版本并生成发布说明

set -e

BINARY_NAME="cos-uploader"
VERSION=${VERSION:-$(date +"%Y%m%d-%H%M%S")}
DIST_DIR="dist"
RELEASE_DIR="release"
PLATFORMS=("darwin" "linux" "windows")
ARCHITECTURES=("amd64" "arm64")

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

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

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
}

# 创建完整发布包
create_release() {
    log_step "Creating release for version $VERSION"

    # 清理旧目录
    rm -rf "$RELEASE_DIR"
    mkdir -p "$RELEASE_DIR"

    # 构建所有平台
    log_info "Building all platforms..."
    make build-all VERSION="$VERSION"

    # 创建发布包
    log_info "Creating distribution packages..."
    make package VERSION="$VERSION"

    # 创建checksums
    log_info "Generating checksums..."
    make checksums VERSION="$VERSION"

    # 复制包到发布目录
    cp -r "$DIST_DIR/packages" "$RELEASE_DIR/"

    # 创建发布说明
    create_release_notes

    # 创建安装脚本
    create_install_script

    log_success "Release created successfully in $RELEASE_DIR/"
}

# 创建发布说明
create_release_notes() {
    cat > "$RELEASE_DIR/RELEASE.md" << EOF
# COS Uploader Release $VERSION

发布时间: $(date +"%Y-%m-%d %H:%M:%S")

## 下载链接

### macOS (Darwin)
- [Intel x86_64](packages/$BINARY_NAME-$VERSION-darwin-amd64.tar.gz)
- [Apple Silicon ARM64](packages/$BINARY_NAME-$VERSION-darwin-arm64.tar.gz)

### Linux
- [x86_64](packages/$BINARY_NAME-$VERSION-linux-amd64.tar.gz)
- [ARM64](packages/$BINARY_NAME-$VERSION-linux-arm64.tar.gz)

### Windows
- [x86_64](packages/$BINARY_NAME-$VERSION-windows-amd64.zip)
- [ARM64](packages/$BINARY_NAME-$VERSION-windows-arm64.zip)

## 安装说明

### macOS / Linux
\`\`\`bash
# 下载对应平台的二进制文件
tar -xzf $BINARY_NAME-$VERSION-darwin-amd64.tar.gz  # Intel Mac
tar -xzf $BINARY_NAME-$VERSION-darwin-arm64.tar.gz  # Apple Silicon
tar -xzf $BINARY_NAME-$VERSION-linux-amd64.tar.gz  # Linux x86_64
tar -xzf $BINARY_NAME-$VERSION-linux-arm64.tar.gz  # Linux ARM64

# 移动到PATH目录
sudo mv $BINARY_NAME-* /usr/local/bin/cos-uploader
sudo chmod +x /usr/local/bin/cos-uploader
\`\`\`

### Windows
\`\`\`powershell
# 下载对应平台的zip文件
# 解压后，将exe文件移动到PATH目录或创建符号链接
\`\`\`

## 验证安装
\`\`\`bash
cos-uploader --help
\`\`\`

## 校验文件完整性
\`\`\`bash
sha256sum -c packages/$BINARY_NAME-$VERSION-checksums.txt
\`\`\`

## 使用示例
\`\`\`bash
cos-uploader -c config.toml local-file.txt remote-file.txt
\`\`\`

## 系统要求
- Go 1.18+ (如需从源码构建)
- 网络连接 (用于访问腾讯云COS)

## 问题反馈
如有问题请通过以下方式反馈：
- 提交 Issue
- 发送邮件到维护者
EOF
}

# 创建安装脚本
create_install_script() {
    cat > "$RELEASE_DIR/install.sh" << 'EOF'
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
EOF

    chmod +x "$RELEASE_DIR/install.sh"
}

# 创建Docker支持
create_docker_files() {
    log_info "Creating Docker support files..."

    # 创建Dockerfile
    cat > "$RELEASE_DIR/Dockerfile" << EOF
FROM golang:1.21-alpine AS builder

WORKDIR /app
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags "-s -w" -o cos-uploader .

FROM alpine:latest
RUN apk --no-cache add ca-certificates
WORKDIR /root/
COPY --from=builder /app/cos-uploader .
ENTRYPOINT ["./cos-uploader"]
EOF

    # 创建docker-compose.yml
    cat > "$RELEASE_DIR/docker-compose.yml" << EOF
version: '3.8'
services:
  cos-uploader:
    build: .
    volumes:
      - ./config.toml:/root/config.toml
      - ./uploads:/root/uploads
    environment:
      - TZ=Asia/Shanghai
EOF

    log_success "Docker files created"
}

# 创建homebrew formula
create_homebrew_formula() {
    log_info "Creating Homebrew formula..."

    cat > "$RELEASE_DIR/cos-uploader.rb" << EOF
class CosUploader < Formula
  desc "COS file uploader tool"
  homepage "https://github.com/yourusername/cos-uploader"
  url "https://github.com/yourusername/cos-uploader/archive/v$VERSION.tar.gz"
  sha256 "$(sha256sum "$RELEASE_DIR/packages/$BINARY_NAME-$VERSION-darwin-amd64.tar.gz" | cut -d' ' -f1)"
  license "MIT"

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w")
  end

  test do
    system "#{bin}/cos-uploader", "--help"
  end
end
EOF

    log_success "Homebrew formula created"
}

# 显示帮助
show_help() {
    cat << EOF
COS Uploader Package Script

USAGE:
    $0 [COMMAND]

COMMANDS:
    release          Create complete release package
    docker          Create Docker support files
    homebrew        Create Homebrew formula
    clean           Clean all build artifacts
    help            Show this help

EXAMPLES:
    $0 release                    # Create release with auto version
    VERSION=1.0.0 $0 release      # Create specific version release
    $0 docker                     # Create Docker files only
    $0 homebrew                   # Create Homebrew formula only
    $0 clean                      # Clean everything
EOF
}

# 主函数
main() {
    local command=${1:-"release"}

    case $command in
        "release")
            create_release
            log_success "Release package created successfully!"
            log_info "Release contents:"
            ls -la "$RELEASE_DIR/"
            ;;

        "docker")
            create_docker_files
            log_success "Docker support files created!"
            ;;

        "homebrew")
            create_homebrew_formula
            log_success "Homebrew formula created!"
            ;;

        "clean")
            log_info "Cleaning all build artifacts..."
            rm -rf "$DIST_DIR" "$RELEASE_DIR"
            make clean
            log_success "Cleaned up"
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

main "$@"