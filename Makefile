SHELL := /bin/bash

.PHONY: help setup install test lint format check-example sync-example mock mock-test contract-test clean

help:
	@echo "HGSwift commands:"
	@echo "  make setup          - Install XcodeGen, SwiftLint, and SwiftFormat via Homebrew"
	@echo "  make install        - Create a new project interactively in Out/"
	@echo "  make test           - Run unit tests for the Template Swift packages"
	@echo "  make lint           - Run SwiftLint and SwiftFormat in check mode"
	@echo "  make format         - Format Swift code with SwiftFormat"
	@echo "  make check-example  - Verify Examples/MultiPlatformApp matches Template/"
	@echo "  make sync-example   - Regenerate Examples/MultiPlatformApp from Template/"
	@echo "  make mock           - Start the stateful local mock server on port 4010"
	@echo "  make mock-test      - Run Node smoke tests against the mock server"
	@echo "  make contract-test  - Run Swift contract tests against an ephemeral mock server"
	@echo "  make clean          - Remove generated projects in Out/"

setup:
	brew install xcodegen swiftlint swiftformat

install:
	swift installer.swift

test:
	cd Template/Packages && swift test

lint:
	swiftlint lint --config .swiftlint.yml
	swiftformat --lint --config .swiftformat Template

format:
	swiftformat --config .swiftformat Template

check-example:
	./scripts/sync-example.sh --check

sync-example:
	./scripts/sync-example.sh --sync

mock:
	node Template/mocks/server/server.mjs

mock-test:
	node Template/mocks/server/smoke-test.mjs

contract-test:
	@set -e; \
	PORT=$$(node -e 'const net=require("node:net");const s=net.createServer();s.listen(0,"127.0.0.1",()=>{console.log(s.address().port);s.close();});'); \
	PORT=$$PORT node Template/mocks/server/server.mjs & \
	SERVER_PID=$$!; \
	trap "kill $$SERVER_PID 2>/dev/null || true" EXIT; \
	READY=0; \
	for i in $$(seq 1 50); do \
		if curl -fsS "http://127.0.0.1:$$PORT/health" >/dev/null 2>&1; then READY=1; break; fi; \
		sleep 0.2; \
	done; \
	if [ "$$READY" -ne 1 ]; then echo "Mock server did not become ready on port $$PORT" >&2; exit 1; fi; \
	cd Template/Packages && MOCK_SERVER_URL="http://127.0.0.1:$$PORT" swift test --filter ContractTests

clean:
	rm -rf Out
