# tuist-layer-rules

[![CI](https://github.com/YoungHaYou/tuist-layer-rules/actions/workflows/ci.yml/badge.svg)](https://github.com/YoungHaYou/tuist-layer-rules/actions/workflows/ci.yml)
![Tuist 4](https://img.shields.io/badge/Tuist-4-333333)
![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)

**모듈 의존 규칙을 코드 리뷰가 아니라 빌드가 지키게 하는 Tuist 템플릿.**

> "Feature 끼리 직접 참조하지 말자." 이런 규칙은 코드 리뷰로는 몇 달을 못 버팁니다.
> 규칙을 **프로젝트 정의(Tuist 매니페스트)에 코드로** 적고, 어기면 빌드가 멈추게 합니다.

```bash
tuist generate                      # 정상: 프로젝트 생성, 테스트 3개 통과

TUIST_BREAK_RULE=1 tuist generate   # 규칙을 일부러 어긴 그래프
xcodebuild -workspace LayerRules.xcworkspace -scheme LayerRules-Workspace \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

규칙을 어기면 이렇게 빌드가 멈춥니다 (실제 출력):

```
error: 레이어 규칙 위반 - FeatureTransfer → Data: feature 층은 data 층을 의존할 수 없습니다
error: 레이어 규칙 위반 - FeatureTransfer → FeatureAccount: feature 층은 feature 층을 의존할 수 없습니다
** BUILD FAILED **
```

## 규칙

```mermaid
flowchart TB
    App --> FeatureAccount & FeatureTransfer & Data
    FeatureAccount & FeatureTransfer --> Domain & DesignSystem
    Data --> Domain
    FeatureTransfer -. ✗ .-> FeatureAccount
    FeatureTransfer -. ✗ .-> Data
```

| 층 | 의존해도 되는 층 | 이유 |
|---|---|---|
| app | feature · data · domain · core | 조립하는 곳. 구현을 만들어 Feature 에 넘긴다 |
| feature | domain · core | 화면은 프로토콜만 안다. 다른 화면을 직접 부르지 않는다 |
| data | domain · core | 저장·통신 구현 |
| domain | 없음 | 업무 규칙(이체 한도, 잔액 검사)은 아무것도 모른다 |
| core | 없음 | 디자인 시스템 같은 공통 부품 |

## 어떻게 동작하나

**1. 모듈 그래프가 곧 아키텍처 문서입니다** — [`Project.swift`](Project.swift)

```swift
let domain          = Module("Domain", layer: .domain, hasTests: true)
let data            = Module("Data", layer: .data, dependencies: [domain])
let featureAccount  = Module("FeatureAccount", layer: .feature, dependencies: [domain, designSystem])
let featureTransfer = Module("FeatureTransfer", layer: .feature, dependencies: [domain, designSystem], hasDemo: true)
let app             = Module("App", layer: .app, dependencies: [featureAccount, featureTransfer, data, domain])
```

**2. 층마다 허용 목록이 있습니다** — [`Module.swift`](Tuist/ProjectDescriptionHelpers/Module.swift)

```swift
var allowed: Set<Layer> {
    switch self {
    case .app:     [.feature, .data, .domain, .core]
    case .feature: [.domain, .core]          // Feature 끼리는 서로 모른다
    case .data:    [.domain, .core]
    case .domain:  []
    case .core:    []
    }
}
```

**3. 어긴 모듈에는 빌드 첫 단계에서 실패하는 스크립트를 붙입니다.** Xcode 이슈 내비게이터에 `error:` 로 떠서 누가 어디를 어겼는지 바로 보입니다.

> 처음에는 매니페스트에서 `fatalError` 로 생성을 막았는데, Tuist 가 매니페스트의 오류 출력을 숨겨서 "signal code 5" 만 보였습니다. 개발자가 이유를 알 수 없는 실패는 규칙을 우회하게 만들기 때문에, 메시지가 보이는 빌드 오류로 바꿨습니다.

## 내 프로젝트에 쓰기

1. [`Tuist/ProjectDescriptionHelpers/Module.swift`](Tuist/ProjectDescriptionHelpers/Module.swift) 를 복사합니다.
2. `Layer.allowed` 를 팀 규칙에 맞게 고칩니다 (예: `feature` 가 `data` 의 인터페이스 모듈만 보게).
3. `Project.swift` 에서 모듈을 `Module(...)` 로 선언하고 `ModuleGraph.targets(...)` 로 타깃을 만듭니다.

CI 에는 "규칙을 어긴 그래프는 반드시 빌드가 실패한다" 는 검사도 넣어 두었습니다([`ci.yml`](.github/workflows/ci.yml)). 규칙 검사가 조용히 꺼지는 일을 막습니다.

## 같이 넣은 것

- **Feature 별 Demo 앱** (`FeatureTransferDemo`): 로그인·인증을 거치지 않고 이체 화면 하나만 띄워 개발합니다. 가짜 저장소를 직접 넣으므로 Data 층도 필요 없습니다.
- **업무 규칙은 Domain 에**: 잔액·같은 계좌·0원 검사를 `TransferUseCase` 에 두고 Swift Testing 으로 고정했습니다. 화면에서 같은 검사를 다시 쓰지 않습니다.
- **화면 이동은 App 이 넘겨 준 클로저로**: `TransferView` 는 계좌 목록 화면을 import 하지 않습니다.
- **`.xcodeproj` 는 git 에 넣지 않습니다.** 생성물이라 머지 충돌이 사라집니다.

**환경**: Tuist 4 · Xcode 26 · iOS 17+

## License

MIT
