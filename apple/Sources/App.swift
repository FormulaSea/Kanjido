import SwiftUI

@main
struct KanjidoApp: App {
    @StateObject private var store = Store()
    @StateObject private var nav = Nav()

    init() {
        Db.load()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(nav)
                .preferredColorScheme(store.theme.p.dark ? .dark : .light)
                .tint(store.theme.accent)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    var body: some View {
        GeometryReader { geo in
            layout(wide: geo.size.width >= 1000)
        }
    }

    private func layout(wide: Bool) -> some View {
        let th = store.theme
        return ZStack {
            th.p.bg.ignoresSafeArea()
            Scenery(p: th.p, accent: th.accent, showPath: nav.tab == .today && store.onboarded,
                    progress: progress, level: store.s.level, style: store.s.background)
                .opacity(nav.tab == .today || !store.onboarded ? 1 : 0.55)
                .animation(Motion.normal, value: nav.tab)
                .ignoresSafeArea()
            if !store.onboarded {
                WelcomeView()
            } else if wide {
                HStack(spacing: 0) {
                    Sidebar().padding(.leading, 16).padding(.vertical, 16)
                    content.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .safeAreaInset(edge: .bottom) { TabBar().padding(.bottom, 4) }
            }
        }
        .foregroundStyle(th.ink)
        .sheet(item: $nav.detail) { item in
            KanjiDetailView(char: item.id)
                .environmentObject(store).environmentObject(nav)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $nav.showLookup) {
            LookupView().environmentObject(store).environmentObject(nav)
        }
        .sheet(isPresented: $nav.showProfile) {
            ProfileView().environmentObject(store).environmentObject(nav)
        }
        .fullScreenCover(isPresented: $nav.showSession) {
            SessionView().environmentObject(store).environmentObject(nav)
                .preferredColorScheme(th.p.dark ? .dark : .light)
        }
    }

    private var progress: Double {
        let list = Db.ofLevel(store.s.level)
        return list.isEmpty ? 0 : Double(store.knownIn(store.s.level)) / Double(list.count)
    }

    private var content: some View {
        tabContent.enter(nav.tab, x: nav.forward ? 28 : -28, y: 0)
    }

    @ViewBuilder private var tabContent: some View {
        switch nav.tab {
        case .today: TodayView()
        case .levels: LevelsView()
        case .review: ReviewView()
        case .write: WriteView(chars: nav.writeChars).id(nav.writeChars ?? [])
        }
    }
}

struct LogoMark: View {
    @EnvironmentObject var store: Store
    var size: CGFloat = 36
    var body: some View {
        let th = store.theme
        Text("道")
            .font(.mincho(size * 0.56))
            .foregroundStyle(th.paper)
            .frame(width: size, height: size)
            .background(th.ink, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Path { p in
                    p.move(to: .zero); p.addLine(to: CGPoint(x: size * 0.3, y: 0)); p.addLine(to: CGPoint(x: size * 0.3, y: size * 0.3)); p.closeSubpath()
                }
                .fill(th.accent)
                .frame(width: size * 0.3, height: size * 0.3)
            }
            .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// iPad: yüzen cam kenar menüsü.
struct Sidebar: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Namespace private var space

    var body: some View {
        let th = store.theme
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                LogoMark()
                Text("Kanjidō").font(.title(19))
                Text("漢字道").font(.mincho(12)).foregroundStyle(th.muted)
            }
            .padding(.horizontal, 8).padding(.bottom, 16)
            ForEach(Tab.allCases, id: \.self) { tab in
                let sel = nav.tab == tab
                Button {
                    nav.writeChars = nil
                    nav.tab = tab
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: tab.icon).font(.system(size: 18, weight: .medium)).foregroundStyle(sel ? th.accent : th.muted).frame(width: 24)
                        Text(tab.title).font(.system(size: 16, weight: sel ? .semibold : .regular))
                        Spacer()
                        Text(tab.jp).font(.mincho(12)).foregroundStyle(th.muted)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 48)
                    .background { if sel { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(th.sel).matchedGeometryEffect(id: "sel", in: space) } }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.hit)
                .accessibilityAddTraits(sel ? .isSelected : [])
            }
            Spacer()
            Button {
                nav.showProfile = true
            } label: {
                HStack(spacing: 10) {
                    AvatarView(avatar: store.s.avatar, size: 40)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.s.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                        Text("N\(store.s.level) · \(levelName(store.s.level))").font(.system(size: 12)).foregroundStyle(th.muted)
                    }
                    Spacer()
                    Image(systemName: "gearshape").foregroundStyle(th.muted)
                }
                .padding(12)
                .background(th.sel.opacity(0.6), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.hit)
            .accessibilityLabel("Profil ve ayarlar")
        }
        .foregroundStyle(th.ink)
        .padding(.horizontal, 12).padding(.vertical, 18)
        .animation(Motion.slide, value: nav.tab)
        .frame(width: 240)
        .glassCard(32)
    }
}

/// iPhone: yüzen cam sekme çubuğu.
struct TabBar: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Namespace private var space
    var body: some View {
        let th = store.theme
        HStack(spacing: 4) {
            ForEach(Tab.allCases, id: \.self) { tab in
                let sel = nav.tab == tab
                Button {
                    nav.writeChars = nil
                    nav.tab = tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon).font(.system(size: 18, weight: .medium))
                        Text(tab.title).font(.system(size: 11, weight: sel ? .semibold : .regular))
                    }
                    .foregroundStyle(sel ? th.accent : th.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background { if sel { Capsule().fill(th.sel).matchedGeometryEffect(id: "sel", in: space) } }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.hit)
                .accessibilityAddTraits(sel ? .isSelected : [])
            }
        }
        .animation(Motion.slide, value: nav.tab)
        .padding(6)
        .glassCapsule()
        .padding(.horizontal, 16)
    }
}

/// Sayfa iskeleti: başlık + kaydırılan içerik.
struct Screen<Content: View>: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.horizontalSizeClass) private var hSize
    let title: String
    var jp: String? = nil
    var subtitle: String? = nil
    var maxWidth: CGFloat = 900
    @ViewBuilder var content: () -> Content

    var body: some View {
        let th = store.theme
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let subtitle { Text(subtitle).font(.system(size: 14, weight: .medium)).foregroundStyle(th.muted) }
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(title).font(.title(hSize == .regular ? 34 : 28)).lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1).accessibilityAddTraits(.isHeader)
                            if let jp { Text(jp).font(.mincho(15)).foregroundStyle(th.muted).lineLimit(1) }
                        }
                    }
                    Spacer()
                    HStack(spacing: 10) {
                        Button { nav.showLookup = true } label: {
                            Image(systemName: "magnifyingglass").font(.system(size: 18, weight: .medium)).frame(width: 40, height: 44)
                        }
                        .buttonStyle(.hit)
                        .accessibilityLabel("Dizin: kelime ara")
                        Hanko(days: store.streak)
                        Button { nav.showProfile = true } label: {
                            AvatarView(avatar: store.s.avatar, size: 36).frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Profil ve ayarlar")
                    }
                    .padding(.horizontal, 12).frame(height: 52)
                    .glassCapsule()
                }
                content()
            }
            .frame(maxWidth: maxWidth, alignment: .leading)
            .padding(.horizontal, hSize == .regular ? 28 : 16)
            .padding(.top, hSize == .regular ? 24 : 8)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize) // sığan sayfa kaymaz
    }
}
