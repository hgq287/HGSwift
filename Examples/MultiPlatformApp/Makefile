SHELL := /bin/bash

.PHONY: help generate test mock mock-test contract-test clean

help:
	@echo "Available commands:"
	@echo "  make generate       - Generate the Xcode project with XcodeGen"
	@echo "  make test           - Run all Swift package unit tests"
	@echo "  make mock           - Start the stateful local mock server on port 4010"
	@echo "  make mock-test      - Run Node smoke tests against the mock server"
	@echo "  make contract-test  - Run Swift contract tests against a live local mock server"
	@echo "  make clean          - Remove generated Xcode project and Swift build cache"

generate:
	xcodegen generate

test:
	cd Packages && swift test

mock:
	node mocks/server/server.mjs

mock-test:
	node mocks/server/smoke-test.mjs

contract-test:
	@set -e; 	node mocks/server/server.mjs & 	SERVER_PID=$$!; 	trap "kill $$SERVER_PID 2>/dev/null || true" EXIT; 	sleep 1; 	cd Packages && MOCK_SERVER_URL=http://localhost:4010 swift test --filter ContractTests

clean:
	rm -rf *.xcodeproj Packages/.build
