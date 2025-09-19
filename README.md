

## 测试
```bash
./cos-uploader -c app.toml tests/1.md tests/1.md
```

```json
{"level":"info","msg":"File 'tests/1.md' uploaded successfully to key 'tests/1.md'","time":"2025-09-19 17:54:28"}
```

## 编译

### 快速编译
```bash
# 编译当前平台
make build

# 开发模式编译（快速，无优化）
make dev

# 生产模式编译（优化，stripped符号）
make prod
```

### 多平台编译
```bash
# 编译所有支持的平台
make build-all

# 编译特定平台
make build-darwin-amd64    # macOS Intel
make build-darwin-arm64    # macOS Apple Silicon
make build-linux-amd64     # Linux x86_64
make build-linux-arm64     # Linux ARM64
make build-windows-amd64   # Windows x86_64
make build-windows-arm64   # Windows ARM64
```

### 使用构建脚本
```bash
# 使用构建脚本
./scripts/build.sh build           # 构建当前平台
./scripts/build.sh build-all       # 构建所有平台
./scripts/build.sh package         # 构建并打包所有平台
./scripts/build.sh clean           # 清理构建文件

# 带版本号构建
VERSION=1.0.0 ./scripts/build.sh package
```

### 打包和发布
```bash
# 创建完整发布包
./scripts/package.sh release

# 创建Docker支持文件
./scripts/package.sh docker

# 创建Homebrew formula
./scripts/package.sh homebrew

# 清理所有构建文件
./scripts/package.sh clean
```

### 构建产物说明
- `dist/` - 编译输出目录
- `dist/packages/` - 打包文件目录
- `release/` - 完整发布包目录

### 支持的平台
- **Darwin (macOS)**: Intel x86_64, Apple Silicon ARM64
- **Linux**: x86_64, ARM64
- **Windows**: x86_64, ARM64

### 包格式
- **macOS/Linux**: `.tar.gz` 压缩包
- **Windows**: `.zip` 压缩包
- **Checksums**: SHA256 校验和文件

### 依赖要求
- Go 1.18+
- Make (可选，用于Makefile)
- Bash (用于构建脚本)

### 开发工具
```bash
# 运行测试
make test

# 代码格式化
make fmt

# 代码检查（需要golangci-lint）
make lint

# 查看所有可用命令
make help
```