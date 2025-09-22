BINARY_NAME=cos-uploader
VERSION?=dev
BUILD_TIME?=$(shell date +"%Y%m%d_%H%M%S")
LDFLAGS=-ldflags "-X main.Version=$(VERSION) -X main.BuildTime=$(BUILD_TIME)"

# 编译平台设置
PLATFORMS=darwin linux windows
ARCHITECTURES=amd64 arm64

# 默认平台
DEFAULT_PLATFORM=darwin
DEFAULT_ARCH=amd64

# 输出目录
DIST_DIR=dist

.PHONY: all build clean test install deps build-all package help

# 默认目标
all: build

# 构建当前平台
build:
	go build $(LDFLAGS) -o $(BINARY_NAME) .

# 清理构建文件
clean:
	rm -rf $(BINARY_NAME) $(DIST_DIR)
	go clean

# 运行测试
test:
	go test -v ./...

# 安装到GOPATH
install:
	go install $(LDFLAGS) .

# 下载依赖
deps:
	go mod download
	go mod tidy

# 构建所有平台
build-all: $(foreach platform,$(PLATFORMS),$(foreach arch,$(ARCHITECTURES),build-$(platform)-$(arch)))

# 单个平台构建目标
build-darwin-amd64:
	GOOS=darwin GOARCH=amd64 go build $(LDFLAGS) -o $(DIST_DIR)/darwin-amd64/$(BINARY_NAME) .

build-darwin-arm64:
	GOOS=darwin GOARCH=arm64 go build $(LDFLAGS) -o $(DIST_DIR)/darwin-arm64/$(BINARY_NAME) .

build-linux-amd64:
	GOOS=linux GOARCH=amd64 go build $(LDFLAGS) -o $(DIST_DIR)/linux-amd64/$(BINARY_NAME) .

build-linux-arm64:
	GOOS=linux GOARCH=arm64 go build $(LDFLAGS) -o $(DIST_DIR)/linux-arm64/$(BINARY_NAME) .

build-windows-amd64:
	GOOS=windows GOARCH=amd64 go build $(LDFLAGS) -o $(DIST_DIR)/windows-amd64/$(BINARY_NAME).exe .

build-windows-arm64:
	GOOS=windows GOARCH=arm64 go build $(LDFLAGS) -o $(DIST_DIR)/windows-arm64/$(BINARY_NAME).exe .

# 创建发布包
package: build-all
	@echo "Creating release packages..."
	@mkdir -p $(DIST_DIR)/packages

	# 创建tar.gz包（Linux/Darwin）
	cd $(DIST_DIR) && tar -czf packages/$(BINARY_NAME)-$(VERSION)-darwin-amd64.tar.gz -C darwin-amd64 $(BINARY_NAME)
	cd $(DIST_DIR) && tar -czf packages/$(BINARY_NAME)-$(VERSION)-darwin-arm64.tar.gz -C darwin-arm64 $(BINARY_NAME)
	cd $(DIST_DIR) && tar -czf packages/$(BINARY_NAME)-$(VERSION)-linux-amd64.tar.gz -C linux-amd64 $(BINARY_NAME)
	cd $(DIST_DIR) && tar -czf packages/$(BINARY_NAME)-$(VERSION)-linux-arm64.tar.gz -C linux-arm64 $(BINARY_NAME)

	# 创建zip包（Windows）
	cd $(DIST_DIR) && zip -j packages/$(BINARY_NAME)-$(VERSION)-windows-amd64.zip windows-amd64/$(BINARY_NAME).exe
	cd $(DIST_DIR) && zip -j packages/$(BINARY_NAME)-$(VERSION)-windows-arm64.zip windows-arm64/$(BINARY_NAME).exe

	@echo "Packages created in $(DIST_DIR)/packages/"

# 创建checksums
checksums: package
	cd $(DIST_DIR)/packages && sha256sum *.tar.gz *.zip > $(BINARY_NAME)-$(VERSION)-checksums.txt

# 开发模式构建（快速构建，无优化）
dev:
	go build -o $(BINARY_NAME) .

# 生产模式构建（优化、strip符号）
prod:
	go build $(LDFLAGS) -ldflags "-s -w" -o $(BINARY_NAME) .

# 带版本信息的构建
release:
	$(MAKE) build-all VERSION=$(VERSION)

# 安装git hooks（如果有）
install-hooks:
	if [ -d .git/hooks ]; then \
		cp scripts/githooks/* .git/hooks/ 2>/dev/null || true; \
		chmod +x .git/hooks/* 2>/dev/null || true; \
	fi

# 运行代码检查
lint:
	golangci-lint run

# 格式化代码
fmt:
	go fmt ./...

# 显示帮助
help:
	@echo "Available targets:"
	@echo "  all         - Build for current platform (default)"
	@echo "  build       - Build for current platform"
	@echo "  build-all   - Build for all platforms and architectures"
	@echo "  clean       - Clean build artifacts"
	@echo "  test        - Run tests"
	@echo "  install     - Install to GOPATH"
	@echo "  deps        - Download dependencies"
	@echo "  package     - Create release packages"
	@echo "  checksums   - Generate checksums for packages"
	@echo "  dev         - Development build (fast, no optimization)"
	@echo "  prod        - Production build (optimized, stripped)"
	@echo "  release     - Release build with version"
	@echo "  lint        - Run linter"
	@echo "  fmt         - Format code"
	@echo "  help        - Show this help"
	@echo ""
	@echo "Platform-specific builds:"
	@echo "  build-darwin-amd64    - Build for macOS Intel"
	@echo "  build-darwin-arm64    - Build for macOS Apple Silicon"
	@echo "  build-linux-amd64     - Build for Linux x86_64"
	@echo "  build-linux-arm64     - Build for Linux ARM64"
	@echo "  build-windows-amd64   - Build for Windows x86_64"
	@echo "  build-windows-arm64   - Build for Windows ARM64"