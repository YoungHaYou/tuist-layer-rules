import Foundation
import Domain

/// 실제 앱에서는 API 클라이언트. 여기서는 메모리에 둔다.
public actor InMemoryAccountRepository: AccountRepository {
    private var storage: [String: Account]

    public init(_ accounts: [Account] = [
        Account(id: "A", name: "입출금 통장", balance: 1_250_000),
        Account(id: "B", name: "적금", balance: 300_000),
    ]) {
        storage = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
    }

    public func accounts() async throws -> [Account] {
        storage.values.sorted { $0.id < $1.id }
    }

    public func transfer(from: String, to: String, amount: Decimal) async throws {
        storage[from]?.balance -= amount
        storage[to]?.balance += amount
    }
}
