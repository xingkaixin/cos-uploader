package main

import (
	"os"

	"github.com/pelletier/go-toml/v2"
)

type Config struct {
	COS COSConfig `toml:"cos"`
	Log LogConfig `toml:"log"`
}

type COSConfig struct {
	SecretID   string `toml:"SecretID"`
	SecretKey  string `toml:"SecretKey"`
	BucketName string `toml:"BucketName"`
	AppID      string `toml:"AppID"`
	Region     string `toml:"Region"`
	Domain     string `toml:"Domain"`
	Schema     string `toml:"Schema"`
}

type LogConfig struct {
	Level         string `toml:"Level"`
	Path          string `toml:"Path"`
	RetentionDays int    `toml:"RetentionDays"`
}

func LoadConfig(configPath string) (*Config, error) {
	data, err := os.ReadFile(configPath)
	if err != nil {
		return nil, err
	}

	var config Config
	err = toml.Unmarshal(data, &config)
	if err != nil {
		return nil, err
	}

	return &config, nil
}

func (c *Config) Validate() error {
	if c.COS.SecretID == "" {
		return &ConfigError{"COS.SecretID is required"}
	}
	if c.COS.SecretKey == "" {
		return &ConfigError{"COS.SecretKey is required"}
	}
	if c.COS.BucketName == "" {
		return &ConfigError{"COS.BucketName is required"}
	}
	if c.COS.AppID == "" {
		return &ConfigError{"COS.AppID is required"}
	}
	if c.COS.Region == "" {
		return &ConfigError{"COS.Region is required"}
	}
	if c.COS.Domain == "" {
		return &ConfigError{"COS.Domain is required"}
	}
	if c.COS.Schema == "" {
		return &ConfigError{"COS.Schema is required"}
	}
	if c.Log.Level == "" {
		return &ConfigError{"Log.Level is required"}
	}
	if c.Log.Path == "" {
		return &ConfigError{"Log.Path is required"}
	}
	if c.Log.RetentionDays <= 0 {
		return &ConfigError{"Log.RetentionDays must be positive"}
	}
	return nil
}

type ConfigError struct {
	Message string
}

func (e *ConfigError) Error() string {
	return e.Message
}
