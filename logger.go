package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/sirupsen/logrus"
)

type Logger struct {
	*logrus.Logger
}

func NewLogger(config *LogConfig) (*Logger, error) {
	log := logrus.New()

	level, err := logrus.ParseLevel(config.Level)
	if err != nil {
		level = logrus.InfoLevel
	}
	log.SetLevel(level)

	// 创建带日期的日志文件
	logFile, err := createDailyLogFile(config.Path)
	if err != nil {
		return nil, err
	}

	// 设置日志输出到文件
	log.SetOutput(logFile)

	log.SetFormatter(&logrus.TextFormatter{
		TimestampFormat: "2006-01-02 15:04:05",
		FullTimestamp:   true,
		DisableColors:   true,
	})

	log.SetReportCaller(true)

	// 启动时清理过期日志文件
	if err := cleanupOldLogs(config.Path, config.RetentionDays); err != nil {
		return nil, fmt.Errorf("failed to cleanup old logs: %v", err)
	}

	return &Logger{Logger: log}, nil
}

// createDailyLogFile 创建带日期后缀的日志文件
func createDailyLogFile(logPath string) (*os.File, error) {
	// 确保日志目录存在
	if err := os.MkdirAll(filepath.Dir(logPath), 0755); err != nil {
		return nil, err
	}

	// 获取文件名和扩展名
	dir := filepath.Dir(logPath)
	filename := filepath.Base(logPath)
	ext := filepath.Ext(filename)
	nameWithoutExt := strings.TrimSuffix(filename, ext)

	// 添加日期后缀
	dateStr := time.Now().Format("2006-01-02")
	dailyLogPath := filepath.Join(dir, fmt.Sprintf("%s_%s%s", nameWithoutExt, dateStr, ext))

	// 创建或打开日志文件
	file, err := os.OpenFile(dailyLogPath, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0644)
	if err != nil {
		return nil, err
	}

	return file, nil
}

// cleanupOldLogs 清理超过保留天数的日志文件
func cleanupOldLogs(logPath string, retentionDays int) error {
	dir := filepath.Dir(logPath)
	filename := filepath.Base(logPath)
	ext := filepath.Ext(filename)
	nameWithoutExt := strings.TrimSuffix(filename, ext)

	// 计算截止日期
	cutoffDate := time.Now().AddDate(0, 0, -retentionDays)

	// 读取目录中的所有文件
	files, err := os.ReadDir(dir)
	if err != nil {
		return err
	}

	for _, file := range files {
		if file.IsDir() {
			continue
		}

		// 检查文件名是否符合我们的日志文件命名格式
		fileName := file.Name()
		if !strings.HasPrefix(fileName, nameWithoutExt+"_") || !strings.HasSuffix(fileName, ext) {
			continue
		}

		// 提取日期部分
		datePart := strings.TrimPrefix(strings.TrimSuffix(fileName, ext), nameWithoutExt+"_")
		if len(datePart) != 10 { // YYYY-MM-DD 格式长度为10
			continue
		}

		// 解析日期
		fileDate, err := time.Parse("2006-01-02", datePart)
		if err != nil {
			continue // 如果日期格式不正确，跳过此文件
		}

		// 如果文件日期早于截止日期，删除文件
		if fileDate.Before(cutoffDate) {
			filePath := filepath.Join(dir, fileName)
			if err := os.Remove(filePath); err != nil {
				fmt.Printf("Warning: failed to remove old log file %s: %v\n", filePath, err)
			} else {
				fmt.Printf("Removed old log file: %s\n", filePath)
			}
		}
	}

	return nil
}