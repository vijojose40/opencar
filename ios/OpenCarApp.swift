import AVKit
import SwiftUI
import UniformTypeIdentifiers
import WebKit

@main
struct OpenCarApp: App {
    var body: some Scene {
        WindowGroup { BrowserView() }
    }
}

struct BrowserView: View {
    @State private var tabs: [BrowserTab] = [BrowserTab()]
    @State private var selectedID: UUID?
    @State private var address = ""
    @State private var showingTabs = false
    @State private var showingBookmarks = false
    @State private var showingHistory = false
    @State private var showingImporter = false
    @State private var playerURL: URL?
    @State private var alertMessage: String?
    @AppStorage("opencar.bookmarks") private var bookmarkStore = "[]"
    @AppStorage("opencar.history") private var historyStore = "[]"
    @Environment(\.openURL) private var openURL

    private var active: BrowserTab {
        tabs.first(where: { $0.id == selectedID }) ?? tabs[0]
    }

    private var bookmarks: [SavedPage] { decode(bookmarkStore) }
    private var history: [SavedPage] { decode(historyStore) }

    var body: some View {
        VStack(spacing: 0) {
            header
            addressBar
            BrowserWebView(tab: active)
                .id(active.id)
                .background(Color.white)
            toolbar
        }
        .background(Color(red: 0.035, green: 0.047, blue: 0.075))
        .preferredColorScheme(.dark)
        .onChange(of: active.currentURL) { value in
            guard let value, !active.isPrivate else { return }
            let page = SavedPage(title: active.pageTitle, url: value.absoluteString)
            var items = history
            items.removeAll { $0.url == page.url }
            items.insert(page, at: 0)
            historyStore = encode(Array(items.prefix(100)))
        }
        .sheet(isPresented: $showingTabs) {
            TabPicker(tabs: tabs, selectedID: active.id, select: selectTab, add: addTab, close: closeTab)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingBookmarks) {
            PageList(title: "Bookmarks", pages: bookmarks, choose: visit)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingHistory) {
            PageList(title: "History", pages: history, choose: visit)
                .presentationDetents([.medium, .large])
        }
        .sheet(item: Binding(get: { playerURL.map(PlayerItem.init) }, set: { playerURL = $0?.url })) { item in
            VideoPlayerView(url: item.url)
                .ignoresSafeArea()
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.movie, .mpeg4Movie, .quickTimeMovie]) { result in
            switch result {
            case .success(let url):
                _ = url.startAccessingSecurityScopedResource()
                playerURL = url
            case .failure(let error):
                alertMessage = error.localizedDescription
            }
        }
        .alert("OpenCar", isPresented: Binding(get: { alertMessage != nil }, set: { if !$0 { alertMessage = nil } })) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: { Text(alertMessage ?? "") }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "safari.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color(red: 0.35, green: 0.82, blue: 0.76))
            Text("OpenCar")
                .font(.system(size: 19, weight: .bold, design: .rounded))
            Spacer()
            if active.isPrivate {
                Label("Private", systemImage: "eye.slash.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.purple)
            }
            Button { showingTabs = true } label: {
                Image(systemName: "square.on.square")
                    .overlay(alignment: .topTrailing) {
                        Text("\(tabs.count)")
                            .font(.system(size: 9, weight: .bold))
                            .offset(x: 6, y: -6)
                    }
            }
            .accessibilityLabel("Tabs")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private var addressBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundStyle(.green)
            TextField("Search or enter address", text: $address)
                .font(.system(size: 15))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .submitLabel(.go)
                .onSubmit(navigate)
            if !address.isEmpty {
                Button { address = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
            }
            Button(action: navigate) { Image(systemName: "arrow.right").fontWeight(.bold) }
                .accessibilityLabel("Go")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 13)
        .frame(height: 46)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private var toolbar: some View {
        HStack(spacing: 0) {
            tool("chevron.left", enabled: active.webView.canGoBack) { active.webView.goBack() }
            tool("chevron.right", enabled: active.webView.canGoForward) { active.webView.goForward() }
            tool("arrow.clockwise") { active.webView.reload() }
            tool("house.fill") { active.load(URL(string: "https://www.google.com")!) }
            Menu {
                Button(active.isDesktop ? "Use mobile site" : "Request desktop site", systemImage: "desktopcomputer") {
                    active.setDesktop(!active.isDesktop)
                }
                Button("New private tab", systemImage: "eye.slash") { addTab(privateMode: true) }
                Button("Bookmark this page", systemImage: "bookmark") { saveBookmark() }
                Button("Bookmarks", systemImage: "bookmark") { showingBookmarks = true }
                Button("History", systemImage: "clock") { showingHistory = true }
                Button("Open video file", systemImage: "play.rectangle") { showingImporter = true }
                Button("Play address as video", systemImage: "play.fill") {
                    guard let url = active.currentURL, AddressResolver.isPlayableMedia(url) else {
                        alertMessage = "Open an MP4 or HLS address first."
                        return
                    }
                    playerURL = url
                }
                Button("Open in Brave", systemImage: "arrow.up.right.square") { openInBrave() }
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.system(size: 21))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
            }
            .tint(Color(red: 0.35, green: 0.82, blue: 0.76))
            .accessibilityLabel("More browser options")
        }
        .foregroundStyle(Color(red: 0.87, green: 0.89, blue: 0.94))
        .padding(.horizontal, 8)
        .padding(.bottom, 5)
        .background(Color(red: 0.055, green: 0.067, blue: 0.098))
    }

    private func tool(_ symbol: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.38)
    }

    private func navigate() {
        guard let url = AddressResolver.resolve(address) else { return }
        address = url.absoluteString
        if AddressResolver.isPlayableMedia(url) { playerURL = url }
        else { active.load(url) }
    }

    private func addTab(privateMode: Bool = false) {
        let tab = BrowserTab(privateMode: privateMode)
        tabs.append(tab)
        selectedID = tab.id
        address = ""
        showingTabs = false
    }

    private func selectTab(_ id: UUID) {
        selectedID = id
        address = tabs.first(where: { $0.id == id })?.currentURL?.absoluteString ?? ""
        showingTabs = false
    }

    private func closeTab(_ id: UUID) {
        guard tabs.count > 1 else { return }
        tabs.removeAll { $0.id == id }
        if selectedID == id { selectedID = tabs.last?.id }
        showingTabs = false
    }

    private func visit(_ page: SavedPage) {
        showingBookmarks = false
        showingHistory = false
        address = page.url
        navigate()
    }

    private func openInBrave() {
        let value = active.currentURL?.absoluteString ?? "https://www.google.com"
        let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
        guard let url = URL(string: "brave://open-url?url=\(encoded)") else { return }
        openURL(url)
    }

    private func saveBookmark() {
        guard let url = active.currentURL else { return }
        var items = bookmarks
        let page = SavedPage(title: active.pageTitle, url: url.absoluteString)
        items.removeAll { $0.url == page.url }
        items.insert(page, at: 0)
        bookmarkStore = encode(items)
    }

    private func decode(_ value: String) -> [SavedPage] {
        guard let data = value.data(using: .utf8),
              let pages = try? JSONDecoder().decode([SavedPage].self, from: data) else { return [] }
        return pages
    }

    private func encode(_ pages: [SavedPage]) -> String {
        guard let data = try? JSONEncoder().encode(pages) else { return "[]" }
        return String(decoding: data, as: UTF8.self)
    }
}

private struct PlayerItem: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

private struct SavedPage: Codable, Identifiable {
    var title: String
    var url: String
    var id: String { url }
}

private final class BrowserTab: NSObject, ObservableObject, Identifiable, WKNavigationDelegate {
    let id = UUID()
    let isPrivate: Bool
    let webView: WKWebView
    @Published var currentURL: URL?
    @Published var pageTitle = "New Tab"
    @Published var isDesktop = false

    init(privateMode: Bool = false) {
        isPrivate = privateMode
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = privateMode ? .nonPersistent() : .default()
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = self
        installContentRules()
        load(URL(string: "https://www.google.com")!)
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    func setDesktop(_ enabled: Bool) {
        isDesktop = enabled
        webView.customUserAgent = enabled
            ? "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
            : nil
        webView.reload()
    }

    private func installContentRules() {
        let rules = #"[{"trigger":{"url-filter":".*","if-domain":["doubleclick.net","googlesyndication.com","googleadservices.com","adservice.google.com","ads-twitter.com"]},"action":{"type":"block"}}]"#
        WKContentRuleListStore.default()?.compileContentRuleList(
            forIdentifier: "OpenCarBalancedProtection",
            encodedContentRuleList: rules
        ) { [weak self] rule, _ in
            guard let rule else { return }
            DispatchQueue.main.async { self?.webView.configuration.userContentController.add(rule) }
        }
    }
}

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        currentURL = webView.url
        pageTitle = webView.title?.isEmpty == false ? (webView.title ?? "Page") : (webView.url?.host ?? "Page")
    }
}

private struct BrowserWebView: UIViewRepresentable {
    @ObservedObject var tab: BrowserTab
    func makeUIView(context: Context) -> WKWebView { tab.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) { }
}

private struct TabPicker: View {
    let tabs: [BrowserTab]
    let selectedID: UUID
    let select: (UUID) -> Void
    let add: (Bool) -> Void
    let close: (UUID) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(tabs) { tab in
                    HStack {
                        Button { select(tab.id) } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(tab.pageTitle).font(.headline).lineLimit(1)
                                Text(tab.currentURL?.host ?? "New tab").font(.caption).foregroundStyle(.secondary)
                                if tab.isPrivate { Label("Private", systemImage: "eye.slash").font(.caption2) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if tabs.count > 1 {
                            Button(role: .destructive) { close(tab.id) } label: { Image(systemName: "xmark.circle") }
                        }
                    }
                    .listRowBackground(tab.id == selectedID ? Color.teal.opacity(0.13) : Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.045, green: 0.055, blue: 0.08))
            .navigationTitle("Tabs")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("New tab", systemImage: "plus") { add(false) }
                        Button("New private tab", systemImage: "eye.slash") { add(true) }
                    } label: { Image(systemName: "plus.circle.fill") }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct PageList: View {
    let title: String
    let pages: [SavedPage]
    let choose: (SavedPage) -> Void

    var body: some View {
        NavigationStack {
            List(pages) { page in
                Button { choose(page) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(page.title).font(.headline).lineLimit(1)
                        Text(page.url).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
            }
            .overlay {
                if pages.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "bookmark").font(.title2)
                        Text("Nothing saved yet").font(.headline)
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.045, green: 0.055, blue: 0.08))
            .navigationTitle(title)
        }
        .preferredColorScheme(.dark)
    }
}

private struct VideoPlayerView: View {
    let url: URL
    @State private var player: AVPlayer?

    var body: some View {
        Group {
            if let player { AVPlayerController(player: player) }
            else { ProgressView().tint(.white) }
        }
        .background(.black)
        .onAppear {
            let video = AVPlayer(url: url)
            player = video
            video.play()
        }
        .onDisappear { player?.pause() }
    }
}

private struct AVPlayerController: UIViewControllerRepresentable {
    let player: AVPlayer
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        return controller
    }
    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        controller.player = player
    }
}
