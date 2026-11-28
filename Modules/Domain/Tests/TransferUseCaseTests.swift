import Foundation
import Testing
@testable import Domain

struct NoopRepository: AccountRepository {
    func accounts() async throws -> [Account] { [] }
    func transfer(from: String, to: String, amount: Decimal) async throws {}
}

@Suite("이체 규칙")
struct TransferUseCaseTests {
    let useCase = TransferUseCase(repository: NoopRepository())
    let a = Account(id: "A", name: "입출금", balance: 10_000)
    let b = Account(id: "B", name: "적금", balance: 0)

    @Test func 잔액_안에서는_통과한다() throws {
        try useCase.validate(from: a, to: b, amount: 10_000)
    }

    @Test func 잔액을_넘으면_남은_금액과_함께_실패한다() {
        #expect(throws: TransferError.insufficientBalance(available: 10_000)) {
            try useCase.validate(from: a, to: b, amount: 10_001)
        }
    }

    @Test func 같은_계좌와_0원은_막는다() {
        #expect(throws: TransferError.sameAccount) { try useCase.validate(from: a, to: a, amount: 1) }
        #expect(throws: TransferError.nonPositiveAmount) { try useCase.validate(from: a, to: b, amount: 0) }
    }
}
