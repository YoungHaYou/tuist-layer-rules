import ProjectDescription
import ProjectDescriptionHelpers

// MARK: - 모듈 그래프 (이 목록이 아키텍처 문서다)

let designSystem    = Module("DesignSystem", layer: .core)
let domain          = Module("Domain", layer: .domain, hasTests: true)
let data            = Module("Data", layer: .data, dependencies: [domain])
let featureAccount  = Module("FeatureAccount", layer: .feature, dependencies: [domain, designSystem])

/// TUIST_BREAK_RULE=1 tuist generate 로 규칙 위반을 일부러 넣어 본다.
let breakRule = Environment.breakRule.getBoolean(default: false)
let featureTransfer = Module(
    "FeatureTransfer", layer: .feature,
    dependencies: [domain, designSystem] + (breakRule ? [featureAccount, data] : []),
    hasDemo: true
)

let app = Module("App", layer: .app, dependencies: [featureAccount, featureTransfer, data, domain])

let modules = [designSystem, domain, data, featureAccount, featureTransfer, app]

// 규칙을 어긴 모듈은 빌드 첫 단계에서 실패한다 (ModuleGraph.guardScripts).

let project = Project(
    name: "LayerRules",
    targets: ModuleGraph.targets(modules, bundlePrefix: "dev.younghayou.layerrules")
)
