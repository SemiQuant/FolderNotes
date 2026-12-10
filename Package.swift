// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "FolderNotes",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "FolderNotes", path: "Sources/FolderNotes")
    ]
)
