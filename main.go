package main

import (
	"fmt"
	"os"
)

func main() {
	args, err := ParseArgs()
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: %v\n", err)
		fmt.Fprintf(os.Stderr, "Usage: %s -c config.toml <local-file> <object-key>\n", os.Args[0])
		os.Exit(1)
	}

	config, err := LoadConfig(args.ConfigPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: failed to load config: %v\n", err)
		os.Exit(1)
	}

	if err := config.Validate(); err != nil {
		fmt.Fprintf(os.Stderr, "Error: invalid config: %v\n", err)
		os.Exit(1)
	}

	logger, err := NewLogger(&config.Log)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: failed to initialize logger: %v\n", err)
		os.Exit(1)
	}

	uploader := NewUploader(&config.COS, logger)

	err = uploader.UploadFile(args.LocalFile, args.ObjectKey)
	if err != nil {
		logger.WithError(err).Errorf("Failed to upload file '%s' to key '%s'", args.LocalFile, args.ObjectKey)
		fmt.Fprintf(os.Stderr, "Error: failed to upload file: %v\n", err)
		os.Exit(1)
	}

	logger.Infof("File '%s' uploaded successfully to key '%s'", args.LocalFile, args.ObjectKey)
	os.Exit(0)
}