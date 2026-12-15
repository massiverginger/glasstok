import SwiftUI

enum Tab: String, CaseIterable, Identifiable {
    case home, explore, inbox, profile
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: "Start"
        case .explore: "Entdecken"
        case .inbox: "Postfach"
        case .profile: "Profil"
        }
    }
    var icon: String {
        switch self {
        case .home: "house.fill"
        case .explore: "magnifyingglass"
        case .inbox: "bubble.left.and.bubble.right.fill"
        case .profile: "person.crop.circle.fill"
        }
    }
    var path: String {
        switch self {
        case .home: "/foryou"
        case .explore: "/explore"
        case .inbox: "/messages"
        case .profile: "/profile"
        }
    }
}

struct ContentView: View {
    @StateObject private var browser = Browser()
    @State private var tab: Tab = .home
    @State private var feed = 1            // 0 = Folge ich, 1 = Für dich
    @State private var showSettings = false
    @State private var barsHidden = false
    @Namespace private var ns

    private let spring = Animation.spring(response: 0.42, dampingFraction: 0.74)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            WebView(web: browser.web).ignoresSafeArea()

            if browser.loading {
                ProgressView()
                    .tint(.white)
                    .padding(16)
                    .glassEffect(.regular, in: .circle)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .overlay(alignment: .top) {
            if !barsHidden { topBar.transition(.move(edge: .top).combined(with: .opacity)) }
        }
        .overlay(alignment: .bottom) {
            if !barsHidden { tabBar.transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .overlay(alignment: .bottomTrailing) {
            if barsHidden {
                Button { withAnimation(spring) { barsHidden = false } } label: {
                    Image(systemName: "chevron.up").font(.system(size: 17, weight: .bold)).frame(width: 46, height: 46)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .padding(.trailing, 18).padding(.bottom, 8)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(spring, value: browser.loading)
        .sheet(isPresented: $showSettings, onDismiss: { browser.apply() }) {
            SettingsView(browser: browser)
                .presentationDetents([.medium, .large])
        }
    }

    // MARK: Obere Leiste

    private var topBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                circleButton(browser.canGoBack ? "chevron.left" : "arrow.clockwise") {
                    if browser.canGoBack { browser.back() } else { browser.web.reload() }
                }

                Spacer(minLength: 0)

                HStack(spacing: 2) {
                    segment("Folge ich", 0, "/following")
                    segment("Für dich", 1, "/foryou")
                }
                .padding(4)
                .glassEffect(.regular.interactive(), in: .capsule)

                Spacer(minLength: 0)

                Menu {
                    Button("Leisten ausblenden", systemImage: "rectangle.compress.vertical") {
                        withAnimation(spring) { barsHidden = true }
                    }
                    Button("Neu laden", systemImage: "arrow.clockwise") { browser.web.reload() }
                    Button("Einstellungen", systemImage: "gearshape") { showSettings = true }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 17, weight: .bold)).frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
        }
    }

    private func segment(_ title: String, _ i: Int, _ path: String) -> some View {
        Button {
            withAnimation(spring) { feed = i; tab = .home }
            browser.go(path)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(feed == i ? Color.white : Color.white.opacity(0.6))
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background {
                    if feed == i {
                        Capsule().fill(.white.opacity(0.18))
                            .matchedGeometryEffect(id: "seg", in: ns)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private func circleButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
    }

    // MARK: Untere Glas-Leiste

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases) { t in
                Button {
                    withAnimation(spring) {
                        tab = t
                        if t == .home { feed = 1 }
                    }
                    browser.go(t.path)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .symbolEffect(.bounce, value: tab == t)
                        Text(t.title).font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundStyle(tab == t ? Color.white : Color.white.opacity(0.55))
                    .background {
                        if tab == t {
                            Capsule().fill(.white.opacity(0.16))
                                .matchedGeometryEffect(id: "tab", in: ns)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.horizontal, 18)
        .padding(.bottom, 2)
    }
}

struct SettingsView: View {
    @ObservedObject var browser: Browser
    @AppStorage("desktop") private var desktop = false
    @AppStorage("theme") private var theme = true
    @AppStorage("hideBanners") private var hideBanners = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Aussehen") {
                    Toggle("Liquid Glass auf TikTok", isOn: $theme)
                    Toggle("„App öffnen“-Hinweise ausblenden", isOn: $hideBanners)
                }
                Section {
                    Picker("Layout", selection: $desktop) {
                        Text("Handy").tag(false)
                        Text("Desktop").tag(true)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("TikTok-Layout")
                } footer: {
                    Text("Falls der Feed im Handy-Layout nicht lädt oder ständig zur App will, probier Desktop.")
                }
                Section {
                    Button("Abmelden und Daten löschen", role: .destructive) {
                        browser.logout()
                        dismiss()
                    }
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
