import SwiftUI
import Domain
import Data
import FeatureAccount
import FeatureTransfer

/// 조립은 App 만 한다: 구현(Data)을 만들어 Feature 에 프로토콜로 넘긴다.
@main
struct LayerRulesApp: App {
    let repository = InMemoryAccountRepository()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                AccountListView(repository: repository)
            }
        }
    }
}
