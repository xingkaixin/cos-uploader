package main

import (
	"context"
	"fmt"
	"net/http"
	"net/url"

	"github.com/tencentyun/cos-go-sdk-v5"
)

type Uploader struct {
	client *cos.Client
	logger *Logger
}

func NewUploader(config *COSConfig, logger *Logger) *Uploader {
	baseURL := fmt.Sprintf("%s://%s-%s.cos.%s.%s",
		config.Schema, config.BucketName, config.AppID, config.Region, config.Domain)
	serviceURL := baseURL

	u, _ := url.Parse(baseURL)
	serviceU, _ := url.Parse(serviceURL)

	b := &cos.BaseURL{
		BucketURL:  u,
		ServiceURL: serviceU,
	}

	client := cos.NewClient(b, &http.Client{
		Transport: &cos.AuthorizationTransport{
			SecretID:  config.SecretID,
			SecretKey: config.SecretKey,
		},
	})

	return &Uploader{
		client: client,
		logger: logger,
	}
}

func (u *Uploader) UploadFile(localFile, objectKey string) error {
	u.logger.Infof("Starting upload: file=%s, object_key=%s", localFile, objectKey)

	_, err := u.client.Object.PutFromFile(context.Background(), objectKey, localFile, nil)
	if err != nil {
		u.logger.WithError(err).Errorf("Upload failed: file=%s, object_key=%s", localFile, objectKey)
		return err
	}

	u.logger.Infof("Upload completed: file=%s, object_key=%s", localFile, objectKey)
	return nil
}
