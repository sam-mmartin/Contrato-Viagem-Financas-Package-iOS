// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "ContratoViagemFinancas",
    platforms: [.iOS(.v26), .macOS(.v13)],
    products: [
        .library(name: "ContratoViagemFinancas", targets: ["ContratoViagemFinancas"]),
    ],
    targets: [
        .target(name: "ContratoViagemFinancas"),
        .testTarget(name: "ContratoViagemFinancasTests",
                   dependencies: ["ContratoViagemFinancas"],
                    resources: [.copy("Fixtures")]),
    ]
)
