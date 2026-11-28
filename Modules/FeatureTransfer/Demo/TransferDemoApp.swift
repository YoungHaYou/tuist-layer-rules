import SwiftUI
import Domain
import FeatureTransfer

/// 이체 화면만 띄우는 데모 앱. Data 층 없이 가짜 저장소를 직접 넣는다.
@main
struct TransferDemoApp: App {
    struct FakeRepository: AccountRepository {
        func accounts() async throws -> [Account] { [] }
        func transfer(from: String, to: String, amount: Decimal) async throws {}
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                TransferView(
                    useCase: TransferUseCase(repository: FakeRepository()),
                    from: Account(id: "A", name: "입출금 통장", balance: 50_000),
                    to: Account(id: "B", name: "적금", balance: 0)
                )
            }
        }
    }
}
