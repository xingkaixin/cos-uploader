# COS Uploader Release 20250919-180548

发布时间: 2025-09-19 18:06:02

## 下载链接

### macOS (Darwin)
- [Intel x86_64](packages/cos-uploader-20250919-180548-darwin-amd64.tar.gz)
- [Apple Silicon ARM64](packages/cos-uploader-20250919-180548-darwin-arm64.tar.gz)

### Linux
- [x86_64](packages/cos-uploader-20250919-180548-linux-amd64.tar.gz)
- [ARM64](packages/cos-uploader-20250919-180548-linux-arm64.tar.gz)

### Windows
- [x86_64](packages/cos-uploader-20250919-180548-windows-amd64.zip)
- [ARM64](packages/cos-uploader-20250919-180548-windows-arm64.zip)

## 安装说明

### macOS / Linux
```bash
# 下载对应平台的二进制文件
tar -xzf cos-uploader-20250919-180548-darwin-amd64.tar.gz  # Intel Mac
tar -xzf cos-uploader-20250919-180548-darwin-arm64.tar.gz  # Apple Silicon
tar -xzf cos-uploader-20250919-180548-linux-amd64.tar.gz  # Linux x86_64
tar -xzf cos-uploader-20250919-180548-linux-arm64.tar.gz  # Linux ARM64

# 移动到PATH目录
sudo mv cos-uploader-* /usr/local/bin/cos-uploader
sudo chmod +x /usr/local/bin/cos-uploader
```

### Windows
```powershell
# 下载对应平台的zip文件
# 解压后，将exe文件移动到PATH目录或创建符号链接
```

## 验证安装
```bash
cos-uploader --help
```

## 校验文件完整性
```bash
sha256sum -c packages/cos-uploader-20250919-180548-checksums.txt
```

## 使用示例
```bash
cos-uploader -c config.toml local-file.txt remote-file.txt
```

## 系统要求
- Go 1.18+ (如需从源码构建)
- 网络连接 (用于访问腾讯云COS)

## 问题反馈
如有问题请通过以下方式反馈：
- 提交 Issue
- 发送邮件到维护者
