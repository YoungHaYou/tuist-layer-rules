import SwiftUI
import Domain
import DesignSystem

public struct AccountListView: View {
    let repository: any AccountRepository
    @State private var accounts: [Account] = []

    public init(repository: any AccountRepository) { self.repository = repository }

    public var body: some View {
        List(accounts) { account in
            HStack { Text(account.name); Spacer(); AmountText(account.balance) }
        }
        .navigationTitle("계좌")
        .task { accounts = (try? await repository.accounts()) ?? [] }
    }
}
