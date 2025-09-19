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
}

func NewUploader(config *COSConfig) *Uploader {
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

	return &Uploader{client: client}
}

func (u *Uploader) UploadFile(localFile, objectKey string) error {
	_, err := u.client.Object.PutFromFile(context.Background(), objectKey, localFile, nil)
	return err
}
