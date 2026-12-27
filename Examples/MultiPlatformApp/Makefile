SHELL := /bin/bash

.PHONY: help generate test clean

help:
	@echo "Available commands:"
	@echo "  make generate  - Generate the Xcode project with XcodeGen"
	@echo "  make test      - Run all Swift package unit tests"
	@echo "  make clean     - Remove generated Xcode project and Swift build cache"

generate:
	xcodegen generate

test:
	cd Packages && swift test

clean:
	rm -rf *.xcodeproj Packages/.build
