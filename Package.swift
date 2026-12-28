// swift-tools-version: 5.9
import PackageDescription

/// Design Accessibly as a package: everything but the app's entry point and icon. The WCAG for Designers
/// app (WCAGforDesigners.xcodeproj) uses it from this folder; Quarto pins it to an exact commit.
///
/// Swift 5 mode, so it can sit beside Quarto's Swift 6 code. Only `DesignAccessiblySession`,
/// `DesignAccessiblyRootView`, `AllAppsMenu` and the hand-over types are public.
let package = Package(
    name: "DesignAccessiblyKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "DesignAccessiblyKit", targets: ["DesignAccessiblyKit"]),
    ],
    targets: [
        .target(
            name: "DesignAccessiblyKit",
            path: "WCAGforDesigners",
            exclude: ["App"],
            sources: ["Design", "Kit", "Model", "Views"],
            // Copied as they are and read through Bundle.module: Quarto has other fonts with the same file names.
            resources: [.copy("Resources/Fonts")]
        ),
        .testTarget(name: "DesignAccessiblyKitTests", dependencies: ["DesignAccessiblyKit"]),
    ]
)
