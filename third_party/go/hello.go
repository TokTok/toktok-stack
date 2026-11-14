package main

import (
	"fmt"

	"golang.org/x/sync/errgroup"
)

func Hello() string {
	var g errgroup.Group
	var greeting string
	g.Go(func() error {
		greeting = "Hello, world"
		return nil
	})
	if err := g.Wait(); err != nil {
		return "error: " + err.Error()
	}
	return greeting
}

func main() {
	fmt.Println(Hello())
}
