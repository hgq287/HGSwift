#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXAMPLE_DIR="${ROOT_DIR}/Examples/MultiPlatformApp"
MODE="${1:---sync}"

if [[ "${MODE}" != "--check" && "${MODE}" != "--sync" ]]; then
  echo "Usage: $0 [--check | --sync]" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

PROJECT_NAME="MultiPlatformApp"
BUNDLE_ID="com.hgswift.MultiPlatformApp"
AUTHOR="Hg Q"
ORG="HGSwift"
COPYRIGHT="Copyright © 2026 Hg Q"

if command -v swift >/dev/null 2>&1; then
  (
    cd "${ROOT_DIR}"
    swift installer.swift \
      --name "${PROJECT_NAME}" \
      --bundle-id "${BUNDLE_ID}" \
      --author "${AUTHOR}" \
      --org "${ORG}" \
      --copyright "${COPYRIGHT}" \
      --output "${TMP_DIR}" \
      --skip-xcodegen >/dev/null
  )
else
  # Fallback renderer using Node.js when Swift is not installed on the host.
  node - "${ROOT_DIR}/Template" "${TMP_DIR}/${PROJECT_NAME}" "${PROJECT_NAME}" "${BUNDLE_ID}" "${AUTHOR}" "${ORG}" "${COPYRIGHT}" <<'NODE'
const fs = require("node:fs");
const path = require("node:path");

const [srcDir, dstDir, projectName, bundleID, author, org, copyright] = process.argv.slice(2);
const ignored = new Set([".DS_Store", ".build", ".swiftpm", "DerivedData", "xcuserdata"]);
const binaryExt = new Set([".png", ".jpg", ".jpeg", ".icns", ".pdf", ".sqlite"]);
const replacements = [
  ["TPLProjectName", projectName],
  ["TPLBundleID", bundleID],
  ["TPLAuthor", author],
  ["TPLOrganization", org],
  ["TPLCopyright", copyright],
];

function renderDir(src, dst) {
  fs.mkdirSync(dst, { recursive: true });
  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    if (ignored.has(entry.name) || entry.name.endsWith(".xcodeproj")) continue;
    const srcPath = path.join(src, entry.name);
    const outName = entry.name.replaceAll("TPLProjectName", projectName);
    const dstPath = path.join(dst, outName);
    if (entry.isDirectory()) {
      renderDir(srcPath, dstPath);
    } else {
      const ext = path.extname(entry.name).toLowerCase();
      if (binaryExt.has(ext)) {
        fs.copyFileSync(srcPath, dstPath);
      } else {
        let content = fs.readFileSync(srcPath, "utf8");
        for (const [token, val] of replacements) {
          if (content.includes(token)) content = content.replaceAll(token, val);
        }
        fs.writeFileSync(dstPath, content, "utf8");
        fs.chmodSync(dstPath, fs.statSync(srcPath).mode);
      }
    }
  }
}

renderDir(srcDir, dstDir);
NODE
fi

RENDERED_DIR="${TMP_DIR}/${PROJECT_NAME}"

if [[ "${MODE}" == "--check" ]]; then
  if diff -ru \
    --exclude='.DS_Store' \
    --exclude='.build' \
    --exclude='.swiftpm' \
    --exclude='DerivedData' \
    --exclude='xcuserdata' \
    --exclude='*.xcodeproj' \
    "${RENDERED_DIR}" "${EXAMPLE_DIR}"; then
    echo "Examples/MultiPlatformApp matches Template/."
  else
    echo "" >&2
    echo "Error: Examples/MultiPlatformApp has drifted from Template/." >&2
    echo "Run 'make sync-example' to regenerate it." >&2
    exit 1
  fi
else
  rm -rf "${EXAMPLE_DIR}"
  mkdir -p "$(dirname "${EXAMPLE_DIR}")"
  cp -R "${RENDERED_DIR}" "${EXAMPLE_DIR}"
  echo "Synced Examples/MultiPlatformApp from Template/."
fi
