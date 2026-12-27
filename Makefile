SHELL := /bin/bash

.PHONY: help setup install test clean

help:
	@echo "HGSwift commands:"
	@echo "  make setup    - Install XcodeGen via Homebrew"
	@echo "  make install  - Create a new project interactively in Out/"
	@echo "  make test     - Run unit tests for the Template Swift packages"
	@echo "  make clean    - Remove generated projects in Out/"

setup:
	brew install xcodegen

install:
	swift installer.swift

test:
	cd Template/Packages && swift test

clean:
	rm -rf Out
