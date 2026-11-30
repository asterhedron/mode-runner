import Foundation
import ModeRunnerCore
import Testing
@testable import ModeRunnerApp

@Test func downloadedAppInstallsUsableExamplesOnlyOnce() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    #expect(try RunnerExampleWorkspace.install(from: root, to: directory))
    let example = directory.appending(path: "config.example.yaml")
    let configuration = try ConfigurationLoader().load(from: example)
    #expect(configuration.tabs.count == 3)
    for tab in configuration.tabs {
        #expect(tab.buttons[0].scripts.count == 2)
        for script in tab.buttons[0].scripts {
            #expect(FileManager.default.fileExists(atPath: try #require(script.cwd) + "/package.json"))
        }
    }
    #expect(configuration.tabs[0].buttons[0].scripts[0].cwd == directory.appending(path: "DemoApplications/cosmic-archive").path)
    #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
        == [".example-initialized", "DemoApplications", "config.example.yaml"])
    try FileManager.default.removeItem(at: example)
    #expect(try !RunnerExampleWorkspace.install(from: root, to: directory))
    #expect(!FileManager.default.fileExists(atPath: example.path))
}

@Test func downloadedAppPreservesExistingWorkspacesAndUnrelatedFiles() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let configuration = directory.appending(path: "config.yaml")
    try "tabs: []".write(to: configuration, atomically: true, encoding: .utf8)
    #expect(try !RunnerExampleWorkspace.install(from: root, to: directory))
    #expect(try String(contentsOf: configuration, encoding: .utf8) == "tabs: []")
    try FileManager.default.removeItem(at: configuration)
    let existing = directory.appending(path: "DemoApplications")
    try FileManager.default.createDirectory(at: existing, withIntermediateDirectories: true)
    let marker = existing.appending(path: "user-file")
    try "preserve".write(to: marker, atomically: true, encoding: .utf8)
    #expect(throws: (any Error).self) { try RunnerExampleWorkspace.install(from: root, to: directory) }
    #expect(try String(contentsOf: marker, encoding: .utf8) == "preserve")
    #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "config.example.yaml").path))
    #expect(!FileManager.default.fileExists(atPath: directory.appending(path: ".example-initialized").path))
}
