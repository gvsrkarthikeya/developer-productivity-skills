// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "swift-notes-api",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/vapor/vapor.git", exact: "4.122.4"),
    ],
    targets: [
        .target(name: "NotesText"),
        .target(name: "NotesCore", dependencies: ["NotesText"]),
        .target(
            name: "NotesAPI",
            dependencies: ["NotesCore", "NotesText", .product(name: "Vapor", package: "vapor")]
        ),
        .executableTarget(
            name: "NotesServer",
            dependencies: ["NotesAPI", "NotesCore", .product(name: "Vapor", package: "vapor")]
        ),
        .testTarget(name: "NotesCoreTests", dependencies: ["NotesCore"]),
        .testTarget(
            name: "NotesAPITests",
            dependencies: ["NotesAPI", "NotesCore", .product(name: "XCTVapor", package: "vapor")]
        ),
    ],
    swiftLanguageModes: [.v5]
)
