package main

import (
	"flag"
	"fmt"
	"os"
)

type Args struct {
	ConfigPath string
	LocalFile  string
	ObjectKey  string
}

func ParseArgs() (*Args, error) {
	flag.Usage = func() {
		fmt.Fprintf(os.Stderr, "Usage: %s -c config.toml <local-file> <object-key>\n", os.Args[0])
		flag.PrintDefaults()
	}

	configPath := flag.String("c", "", "Path to configuration file")
	flag.Parse()

	args := flag.Args()
	if len(args) != 2 {
		return nil, &ArgError{"local file path and object key are required"}
	}

	if *configPath == "" {
		return nil, &ArgError{"configuration file path is required"}
	}

	return &Args{
		ConfigPath: *configPath,
		LocalFile:  args[0],
		ObjectKey:  args[1],
	}, nil
}

type ArgError struct {
	Message string
}

func (e *ArgError) Error() string {
	return e.Message
}