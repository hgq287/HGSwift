#!/usr/bin/env swift

import Foundation

struct InstallerOptions {
    var templateDir: String = "Template"
    var projectName: String?
    var bundleID: String?
    var author: String?
    var organization: String?
    var copyright: String?
    var outputDir: String = "Out"
    var skipXcodeGen: Bool = false
}

func printUsage() {
    print("""
    Usage: swift installer.swift [options]

    Options:
      --name <Name>            Project name (letters and numbers, e.g. MyApp)
      --bundle-id <ID>         Base bundle identifier (e.g. com.example.MyApp)
      --author <Name>          Author name
      --org <Name>             Organization name
      --copyright <Text>       Copyright notice
      --output <Dir>           Output directory (default: Out)
      --template <Dir>         Template folder (default: Template)
      --skip-xcodegen          Skip running xcodegen generate
      -h, --help               Show this help message
    """)
}

func parseArgs(_ args: [String]) -> InstallerOptions {
    var options = InstallerOptions()
    var index = 1

    while index < args.count {
        let arg = args[index]
        func nextValue() -> String {
            guard index + 1 < args.count else {
                fputs("Missing value for \(arg)\n", stderr)
                exit(1)
            }
            index += 1
            return args[index]
        }

        switch arg {
        case "--name":
            options.projectName = nextValue()
        case "--bundle-id":
            options.bundleID = nextValue()
        case "--author":
            options.author = nextValue()
        case "--org":
            options.organization = nextValue()
        case "--copyright":
            options.copyright = nextValue()
        case "--output":
            options.outputDir = nextValue()
        case "--template", "-template":
            options.templateDir = nextValue()
        case "--skip-xcodegen":
            options.skipXcodeGen = true
        case "-h", "--help":
            printUsage()
            exit(0)
        default:
            fputs("Unknown option: \(arg)\n", stderr)
            printUsage()
            exit(1)
        }
        index += 1
    }

    return options
}

func prompt(_ label: String, defaultValue: String) -> String {
    print("\n> \(label) [\(defaultValue)]: ", terminator: "")
    fflush(stdout)
    guard let line = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty else {
        return defaultValue
    }
    return line
}

func isValidProjectName(_ name: String) -> Bool {
    guard let first = name.first, first.isLetter else { return false }
    return name.allSatisfy { $0.isLetter || $0.isNumber }
}

func runCommand(_ executable: String, arguments: [String], in directory: URL) -> Int32 {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = [executable] + arguments
    process.currentDirectoryURL = directory
    do {
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    } catch {
        return -1
    }
}

let ignoredNames: Set<String> = [
    ".DS_Store",
    ".build",
    ".swiftpm",
    "DerivedData",
    "xcuserdata"
]

func shouldSkip(_ url: URL) -> Bool {
    let name = url.lastPathComponent
    return ignoredNames.contains(name) || name.hasSuffix(".xcodeproj")
}

/// Copies a directory tree while skipping local build caches and Xcode user data.
func copyTemplateDirectory(from source: URL, to destination: URL, using fm: FileManager) throws {
    try fm.createDirectory(at: destination, withIntermediateDirectories: true)
    let entries = try fm.contentsOfDirectory(
        at: source,
        includingPropertiesForKeys: [.isDirectoryKey],
        options: []
    )

    for entry in entries {
        if shouldSkip(entry) {
            continue
        }
        let target = destination.appendingPathComponent(entry.lastPathComponent)
        let isDir = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        if isDir {
            try copyTemplateDirectory(from: entry, to: target, using: fm)
        } else {
            try fm.copyItem(at: entry, to: target)
        }
    }
}

let fm = FileManager.default
var options = parseArgs(CommandLine.arguments)

let currentDir = URL(fileURLWithPath: fm.currentDirectoryPath, isDirectory: true)
let templateURL = currentDir.appendingPathComponent(options.templateDir, isDirectory: true)

guard fm.fileExists(atPath: templateURL.path) else {
    fputs("Error: Template folder not found at \(templateURL.path)\n", stderr)
    exit(1)
}

let projectName = options.projectName ?? prompt("Project Name", defaultValue: "MyApp")
guard isValidProjectName(projectName) else {
    fputs("Error: Project name '\(projectName)' must start with a letter and contain only letters and numbers.\n", stderr)
    exit(1)
}

let bundleID = options.bundleID ?? prompt("Bundle Identifier", defaultValue: "com.hgswift.\(projectName)")
let author = options.author ?? prompt("Author", defaultValue: "Hg Q")
let organization = options.organization ?? prompt("Organization", defaultValue: "HGSwift")
let year = Calendar.current.component(.year, from: Date())
let copyright = options.copyright ?? prompt("Copyright", defaultValue: "Copyright © \(year) \(author)")

let outputBaseURL = options.outputDir.hasPrefix("/")
    ? URL(fileURLWithPath: options.outputDir, isDirectory: true)
    : currentDir.appendingPathComponent(options.outputDir, isDirectory: true)
let destinationURL = outputBaseURL.appendingPathComponent(projectName, isDirectory: true)

if fm.fileExists(atPath: destinationURL.path) {
    fputs("Error: Destination already exists at \(destinationURL.path). Remove it or choose another output folder.\n", stderr)
    exit(1)
}

do {
    try fm.createDirectory(at: outputBaseURL, withIntermediateDirectories: true)
    try copyTemplateDirectory(from: templateURL, to: destinationURL, using: fm)
} catch {
    fputs("Error copying template: \(error.localizedDescription)\n", stderr)
    exit(1)
}

let replacements: [(String, String)] = [
    ("TPLProjectName", projectName),
    ("TPLBundleID", bundleID),
    ("TPLAuthor", author),
    ("TPLOrganization", organization),
    ("TPLCopyright", copyright)
]

let binaryExtensions: Set<String> = ["png", "jpg", "jpeg", "icns", "pdf", "sqlite"]

var directoriesToRename: [URL] = []

if let enumerator = fm.enumerator(at: destinationURL, includingPropertiesForKeys: [.isDirectoryKey]) {
    for case let fileURL as URL in enumerator {
        if shouldSkip(fileURL) {
            enumerator.skipDescendants()
            continue
        }

        let isDir = (try? fileURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        if isDir {
            if fileURL.lastPathComponent.contains("TPLProjectName") {
                directoriesToRename.append(fileURL)
            }
            continue
        }

        if !binaryExtensions.contains(fileURL.pathExtension.lowercased()),
           var content = try? String(contentsOf: fileURL, encoding: .utf8) {
            var changed = false
            for (token, value) in replacements where content.contains(token) {
                content = content.replacingOccurrences(of: token, with: value)
                changed = true
            }
            if changed {
                try? content.write(to: fileURL, atomically: true, encoding: .utf8)
            }
        }

        if fileURL.lastPathComponent.contains("TPLProjectName") {
            let newName = fileURL.lastPathComponent.replacingOccurrences(of: "TPLProjectName", with: projectName)
            let newURL = fileURL.deletingLastPathComponent().appendingPathComponent(newName)
            try? fm.moveItem(at: fileURL, to: newURL)
        }
    }
}

for dirURL in directoriesToRename.reversed() {
    let newName = dirURL.lastPathComponent.replacingOccurrences(of: "TPLProjectName", with: projectName)
    let newURL = dirURL.deletingLastPathComponent().appendingPathComponent(newName)
    try? fm.moveItem(at: dirURL, to: newURL)
}

print("\nCreated \(projectName) at \(destinationURL.path)")

if !options.skipXcodeGen {
    let status = runCommand("xcodegen", arguments: ["generate"], in: destinationURL)
    if status == 0 {
        print("Generated \(projectName).xcodeproj with XcodeGen.")
    } else {
        print("Skipped XcodeGen (not installed or failed). Run 'xcodegen generate' inside \(destinationURL.path).")
    }
}

print("Done! Run 'cd \(destinationURL.path)/Packages && swift test' to verify unit tests.")
