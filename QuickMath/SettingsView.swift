import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @AppStorage("quickmath.theme") private var themeRaw = AppTheme.system.rawValue

    @State private var showPaywall = false
    @State private var showDeleteConfirm = false

    private var theme: Binding<AppTheme> {
        Binding(
            get: { AppTheme(rawValue: themeRaw) ?? .system },
            set: { themeRaw = $0.rawValue }
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                List {
                    // Pro section
                    Section("Subscription") {
                        if store.isPro {
                            HStack {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(Color.qmAccent)
                                Text("Unwind Pro — Active")
                                    .foregroundStyle(.primary)
                            }
                            Link(destination: URL(string: "https://apps.apple.com/account/subscriptions")!) {
                                Label("Manage Subscription", systemImage: "arrow.up.right")
                                    .foregroundStyle(Color.qmAccent)
                            }
                        } else {
                            Button {
                                showPaywall = true
                            } label: {
                                Label("Unlock Unwind Pro", systemImage: "moon.stars")
                                    .foregroundStyle(Color.qmAccent)
                            }
                        }
                        Button("Restore Purchase") {
                            Task { await store.restore() }
                        }
                        .foregroundStyle(.secondary)
                    }

                    // Appearance
                    Section("Appearance") {
                        Picker("Theme", selection: theme) {
                            ForEach(AppTheme.allCases) { t in
                                Text(t.label).tag(t)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // About / Links
                    Section("About") {
                        Link(destination: URL(string: "https://shimondeitel.github.io/unwind-site/privacy.html")!) {
                            Label("Privacy Policy", systemImage: "hand.raised")
                                .foregroundStyle(.primary)
                        }
                        Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                            Label("Terms of Use", systemImage: "doc.text")
                                .foregroundStyle(.primary)
                        }
                    }

                    // Data
                    Section("Data") {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete All Ratings", systemImage: "trash")
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color(uiColor: .systemBackground))
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView().environmentObject(store)
            }
            .confirmationDialog(
                "Delete all ratings?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete Everything", role: .destructive) {
                    appModel.deleteAllData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently remove all day ratings and tags. This cannot be undone.")
            }
        }
    }
}
