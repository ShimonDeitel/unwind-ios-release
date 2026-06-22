import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    private let benefits: [(icon: String, text: String)] = [
        ("calendar", "Full year-in-stars history and best/worst recaps"),
        ("tag", "Tag your days and see what drives good ones"),
        ("bell.badge", "Bedtime reminder and monthly reflection summary")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 28) {

                        // Header
                        VStack(spacing: 12) {
                            Image(systemName: "moon.stars.fill")
                                .font(.system(size: 52))
                                .foregroundStyle(Color.qmAccent)
                            Text("Unwind Pro")
                                .font(.largeTitle.weight(.bold))
                            Text("$0.99 / month. Auto-renews until you cancel.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 8)

                        // Benefits
                        VStack(spacing: 0) {
                            ForEach(benefits.indices, id: \.self) { i in
                                HStack(spacing: 14) {
                                    Image(systemName: benefits[i].icon)
                                        .foregroundStyle(Color.qmAccent)
                                        .frame(width: 24)
                                    Text(benefits[i].text)
                                        .font(.subheadline)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                }
                                .padding(.vertical, 14)
                                if i < benefits.count - 1 {
                                    Divider().padding(.leading, 38)
                                }
                            }
                        }
                        .qmCard()

                        // Subscribe button
                        Button {
                            Haptics.tap()
                            Task { await store.purchase() }
                        } label: {
                            HStack {
                                if store.purchaseInFlight {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("Subscribe for \(store.displayPrice)/month")
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .prominentButton()
                        .disabled(store.purchaseInFlight)

                        // Restore
                        Button("Restore Purchase") {
                            Haptics.tap()
                            Task { await store.restore() }
                        }
                        .font(.subheadline)
                        .foregroundStyle(Color.qmAccent)

                        // Disclosure
                        VStack(spacing: 10) {
                            Text("Subscription automatically renews monthly at \(store.displayPrice) unless cancelled at least 24 hours before the end of the current period. Manage or cancel in your Apple ID account settings.")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .multilineTextAlignment(.center)

                            HStack(spacing: 16) {
                                Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                                    .font(.caption2)
                                    .foregroundStyle(Color.qmAccent)
                                Link("Privacy Policy", destination: URL(string: "https://shimondeitel.github.io/unwind-site/privacy.html")!)
                                    .font(.caption2)
                                    .foregroundStyle(Color.qmAccent)
                            }
                        }
                        .padding(.horizontal, 8)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
            .onChange(of: store.isPro) { _, newVal in
                if newVal { dismiss() }
            }
        }
    }
}
