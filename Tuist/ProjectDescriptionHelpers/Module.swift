import ProjectDescription

/// 모듈이 속한 층. 층마다 의존해도 되는 층이 정해져 있다.
public enum Layer: String, Sendable {
    case app, feature, data, domain, core

    /// 이 층이 의존해도 되는 층.
    var allowed: Set<Layer> {
        switch self {
        case .app:     [.feature, .data, .domain, .core]
        case .feature: [.domain, .core]          // Feature 끼리는 서로 모른다
        case .data:    [.domain, .core]
        case .domain:  []                        // Domain 은 아무것도 모른다
        case .core:    []
        }
    }
}

public struct Module: Sendable {
    public let name: String
    public let layer: Layer
    public let dependencies: [Module]
    public let hasTests: Bool
    public let hasDemo: Bool

    public init(_ name: String, layer: Layer, dependencies: [Module] = [], hasTests: Bool = false, hasDemo: Bool = false) {
        self.name = name
        self.layer = layer
        self.dependencies = dependencies
        self.hasTests = hasTests
        self.hasDemo = hasDemo
    }
}

public enum ModuleGraph {
    /// 한 모듈이 층 규칙을 어긴 의존성.
    public static func violations(of module: Module) -> [String] {
        module.dependencies
            .filter { !module.layer.allowed.contains($0.layer) }
            .map { "\(module.name) → \($0.name): \(module.layer.rawValue) 층은 \($0.layer.rawValue) 층을 의존할 수 없습니다" }
    }

    public static func violations(_ modules: [Module]) -> [String] {
        modules.flatMap(violations(of:))
    }

    /// 규칙을 어긴 모듈에는 빌드 첫 단계에서 실패하는 스크립트를 붙인다.
    /// Xcode 이슈 내비게이터에 "error: 레이어 규칙 위반 …" 으로 뜨고 빌드가 멈춘다.
    static func guardScripts(_ module: Module) -> [TargetScript] {
        let found = violations(of: module)
        guard !found.isEmpty else { return [] }
        let lines = found.map { "echo \"error: 레이어 규칙 위반 - \($0)\"" }.joined(separator: "\n")
        return [.pre(script: lines + "\nexit 1", name: "Layer rules", basedOnDependencyAnalysis: false)]
    }

    public static func targets(_ modules: [Module], bundlePrefix: String) -> [Target] {
        modules.flatMap { module -> [Target] in
            let deps: [TargetDependency] = module.dependencies.map { .target(name: $0.name) }
            let root = module.layer == .app ? "App" : "Modules/\(module.name)"
            var targets: [Target] = [
                .target(
                    name: module.name,
                    destinations: .iOS,
                    product: module.layer == .app ? .app : .staticFramework,
                    bundleId: "\(bundlePrefix).\(module.name)",
                    deploymentTargets: .iOS("17.0"),
                    infoPlist: module.layer == .app ? .extendingDefault(with: ["UILaunchScreen": [:]]) : .default,
                    sources: ["\(root)/Sources/**"],
                    scripts: guardScripts(module),
                    dependencies: deps
                ),
            ]
            if module.hasTests {
                targets.append(.target(
                    name: "\(module.name)Tests",
                    destinations: .iOS,
                    product: .unitTests,
                    bundleId: "\(bundlePrefix).\(module.name)Tests",
                    deploymentTargets: .iOS("17.0"),
                    sources: ["\(root)/Tests/**"],
                    dependencies: [.target(name: module.name)]
                ))
            }
            if module.hasDemo {
                // 화면 하나만 띄우는 앱. 로그인·인증을 거치지 않고 그 화면부터 개발한다.
                targets.append(.target(
                    name: "\(module.name)Demo",
                    destinations: .iOS,
                    product: .app,
                    bundleId: "\(bundlePrefix).\(module.name)Demo",
                    deploymentTargets: .iOS("17.0"),
                    infoPlist: .extendingDefault(with: ["UILaunchScreen": [:]]),
                    sources: ["\(root)/Demo/**"],
                    dependencies: [.target(name: module.name)]
                ))
            }
            return targets
        }
    }
}
