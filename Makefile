SHELL := /bin/bash

.PHONY: help setup install test mock mock-test contract-test clean

help:
	@echo "HGSwift commands:"
	@echo "  make setup          - Install XcodeGen via Homebrew"
	@echo "  make install        - Create a new project interactively in Out/"
	@echo "  make test           - Run unit tests for the Template Swift packages"
	@echo "  make mock           - Start the stateful local mock server on port 4010"
	@echo "  make mock-test      - Run Node smoke tests against the mock server"
	@echo "  make contract-test  - Run Swift contract tests against a live local mock server"
	@echo "  make clean          - Remove generated projects in Out/"

setup:
	brew install xcodegen

install:
	swift installer.swift

test:
	cd Template/Packages && swift test

mock:
	node Template/mocks/server/server.mjs

mock-test:
	node Template/mocks/server/smoke-test.mjs

contract-test:
	@set -e; 	node Template/mocks/server/server.mjs & 	SERVER_PID=$$!; 	trap "kill $$SERVER_PID 2>/dev/null || true" EXIT; 	sleep 1; 	cd Template/Packages && MOCK_SERVER_URL=http://localhost:4010 swift test --filter ContractTests

clean:
	rm -rf Out
