import SwiftUI
import StoreKit
import PanchapakshiCore

struct PaywallView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID = AppConfig.yearlyProductID
    @State private var buying = false

    private let benefits = [
        ("calendar", "Planner for any date, a year ahead"),
        ("bell.badge", "Alerts before your excellent windows"),
        ("person.2", "Birds for family and friends"),
        ("square.grid.3x1.below.line.grid.1x2", "Every sub-period, every yamam")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 6) {
                    ForEach(Bird.allCases) { BirdGlyph(bird: $0, size: 40) }
                }
                .padding(.top, 28)
                Text("Panchapakshi Pro").font(.display(32))
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(benefits, id: \.1) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.0).foregroundStyle(Theme.gold).frame(width: 24)
                            Text(item.1)
                        }
                    }
                }
                .card()

                if store.products.isEmpty {
                    if store.isLoading {
                        ProgressView().padding()
                    } else {
                        Text(store.errorMessage ?? "Plans are not available right now.")
                            .font(.footnote).foregroundStyle(Theme.muted)
                        Button("Try again") { Task { await store.loadProducts() } }
                    }
                } else {
                    ForEach([store.yearly, store.monthly].compactMap { $0 }, id: \.id) { product in
                        planRow(product)
                    }
                }

                Button {
                    guard let product = store.products.first(where: { $0.id == selectedID }) else { return }
                    buying = true
                    Task {
                        let ok = await store.purchase(product)
                        buying = false
                        if ok { dismiss() }
                    }
                } label: {
                    if buying { ProgressView().tint(Theme.onChip) } else { Text(buttonTitle) }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.products.isEmpty || buying)

                HStack(spacing: 14) {
                    Button("Restore") { Task { await store.restore(); if store.isPro { dismiss() } } }
                    Link("Terms", destination: AppConfig.termsURL)
                    Link("Privacy", destination: AppConfig.privacyURL)
                }
                .font(.footnote)
                .foregroundStyle(Theme.muted)

                Text("Payment is charged to your Apple ID. Subscriptions renew automatically unless cancelled at least 24 hours before the end of the period. Manage or cancel in your App Store account settings.")
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .foregroundStyle(Theme.ink)
        .background(AppBackground())
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.headline).padding(10).background(Theme.card, in: Circle())
            }
            .padding(14)
            .accessibilityLabel("Close")
        }
        .alert("Something went wrong", isPresented: Binding(get: { store.errorMessage != nil && !store.products.isEmpty }, set: { if !$0 { store.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var buttonTitle: String {
        guard let p = store.products.first(where: { $0.id == selectedID }) else { return "Continue" }
        if p.trialText != nil { return "Start free trial" }
        return "Subscribe for \(p.displayPrice) / \(p.periodText)"
    }

    private func planRow(_ product: Product) -> some View {
        let on = product.id == selectedID
        let isYearly = product.id == AppConfig.yearlyProductID
        return Button { selectedID = product.id } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isYearly ? "Yearly" : "Monthly").font(.headline)
                    Text([product.trialText, "\(product.displayPrice) / \(product.periodText)"].compactMap { $0 }.joined(separator: ", then "))
                        .font(.footnote).foregroundStyle(Theme.muted)
                }
                Spacer()
                if isYearly, let saving = yearlySaving() {
                    Chip(text: "Save \(saving)%", color: Theme.gold)
                }
            }
            .padding(14)
            .background(on ? Theme.gold.opacity(0.08) : Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? Theme.gold : Theme.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private func yearlySaving() -> Int? {
        guard let y = store.yearly, let m = store.monthly else { return nil }
        let monthly12 = m.price * 12
        guard monthly12 > 0 else { return nil }
        let pct = (1 - y.price / monthly12) * 100
        let v = Int(truncating: NSDecimalNumber(decimal: pct))
        return v > 0 ? v : nil
    }
}
