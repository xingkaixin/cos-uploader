
### 最终需求方案

#### 1. 配置文件 `app.toml`

配置文件将包含两个部分：`[cos]` 用于存储腾讯云的认证信息，`[log]` 用于配置日志系统。这样设计使得所有可变参数都集中管理，易于维护。

**建议的 `app.toml` 结构：**
```toml
# COS 认证与存储桶信息
[cos]
SecretID = "YourSecretID"
SecretKey = "YourSecretKey"
BucketName = "examplebucket"
AppID = "1250000000"
Region = "ap-guangzhou"
Domain = "myqcloud.com" # 可选，如不使用自定义域名则留空或注释掉

# 日志配置
[log]
# 日志级别: "debug", "info", "warn", "error"
Level = "info"
# 日志文件保存路径 (包含文件名)
Path = "/var/log/cos-uploader/upload.log" 
# 日志文件保留天数
RetentionDays = 15
```

#### 2. 命令行工具使用方式

工具的调用方式保持不变，简洁明了：
```bash
# 使用示例
./cos-uploader -c /path/to/app.toml /local/file/to/upload.txt folder/in/bucket/file.txt
```
*   `-c`: 指定配置文件路径。
*   第一个参数: 本地待上传文件的路径。
*   第二个参数: 上传到 OSS 后的对象键 (Object Key)。

#### 3. 程序核心逻辑与行为

工具将严格按照以下逻辑执行：

1.  **启动与参数解析**:
    *   程序启动，使用 Go 的 `flag` 包解析 `-c` 参数，获取配置文件路径。
    *   校验另外两个必需参数（本地文件路径和对象键）是否存在且不为空。如果缺少，将向标准错误输出用法提示并以失败状态码 `1` 退出。

2.  **配置加载与验证**:
    *   使用 `github.com/pelletier/go-toml/v2` 等库加载并解析 `-c` 指定的 `app.toml` 文件。
    *   如果文件不存在、路径错误或 TOML 格式不正确，程序将向标准错误输出错误信息并以失败状态码 `1` 退出。

3.  **日志系统初始化**:
    *   根据 `[log]` 配置节初始化日志系统。
    *   **日志库**: 采用 `github.com/sirupsen/logrus` 作为日志框架。
    *   **滚动与保留**: 结合 `gopkg.in/natefinch/lumberjack.v2` 来处理日志文件的滚动和清理。
        *   `Filename` 将设置为 `log.Path` 的值。
        *   `MaxBackups` 将设置为 `log.RetentionDays` 的值，以控制保留的文件数量。
        *   `MaxSize` (MB) 和 `MaxAge` (days) 也会被适当配置以实现按天滚动和清理。
    *   日志级别将根据 `log.Level` 的值（`"info"`, `"error"`等）进行设置。

4.  **文件上传**:
    *   使用 `[cos]` 配置节中的信息初始化腾讯云 COS Go SDK。
    *   调用 `PutFromFile` 方法执行文件上传。

5.  **结果反馈**:
    *   **上传成功**:
        *   程序以退出码 `0` 正常退出。
        *   不在终端（标准输出/标准错误）打印任何信息。
        *   在日志文件中记录一条 `INFO` 级别的消息，例如：`File '/path/to/local.txt' uploaded successfully to key 'remote/key.txt'`.
    *   **上传失败**:
        *   程序以退出码 `1` 退出。
        *   在标准错误 (`stderr`) 中打印一条简明扼要的错误信息，例如：`Error: failed to upload file: <具体的SDK错误信息>`。
        *   在日志文件中记录一条 `ERROR` 级别的消息，包含完整的错误堆栈和上下文信息，便于排查。