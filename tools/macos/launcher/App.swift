import SwiftUI

@main
struct WinMacApp: App {
    @StateObject private var session = Session()
    @AppStorage("vodkaTheme") private var themeId = "ember"

    var body: some Scene {
        let theme = VodkaTheme.named(themeId)
        Window("Polarized", id: "main") {
            Launcher(s: session, themeId: $themeId)
                .frame(minWidth: 920, minHeight: 660)
                .environment(\.vodkaTheme, theme)
                .preferredColorScheme(theme.colorScheme)
                .tint(theme.accent)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in session.cleanUp() }
        }
        .defaultSize(width: 1040, height: 760)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
    }
}

enum Page: String, CaseIterable {
    case play = "Play"
    case settings = "Settings"
    case saves = "Saves"
    case system = "System"
    case logs = "Logs"

    var icon: String {
        switch self {
        case .play: "play.fill"
        case .settings: "slider.horizontal.3"
        case .saves: "folder.fill"
        case .system: "wrench.and.screwdriver"
        case .logs: "terminal"
        }
    }
}

enum SettingsTab: String, CaseIterable {
    case graphics = "Graphics"
    case world = "World"
    case controls = "Controls"
    case performance = "Performance"
    case advanced = "Advanced"
}

private struct QuickPreset: Identifiable {
    let id: String
    let label: String
    let summary: String
    let values: [String: String?]

    static let all: [QuickPreset] = [
        QuickPreset(
            id: "performance",
            label: "Performance",
            summary: "Series S · 1280 × 720 · Balanced 58% · MVFG 2× (GPU pace) · 250 Hz input · Crowds 40%",
            values: [
                "WINMAC_OUTPUT": "1280x720",
                "WINMAC_UPSCALER_MODE": nil,
                "WINMAC_FIDELITYFX_METALFX": "temporal",
                "WINMAC_FG_MODE": "mvfg2x",
                "WINMAC_FG_PACE_GPU": "1",
                "WINMAC_FPS_CAP": nil,
                "WINMAC_METAL_DISPLAY_SYNC": "1",
                "WINMAC_METAL_PRESENT_DEPTH": "1",
                "WINMAC_INPUT_POLL_MS": "4",
                "WINMAC_CROWD_DENSITY": "0.4",
                "WINMAC_TRAFFIC_DENSITY": "0.4",
                "WINMAC_DRAW_SCALE": "0.6",
                "WINMAC_METAL_AF_MIN": nil,
                "WINMAC_METAL_AMBIENT_SHADE_UNROLL": "1",
                "WINMAC_PACKET_WINDOW": "1",
            ]
        ),
        QuickPreset(
            id: "balanced",
            label: "Balanced (M5)",
            summary: "Series S · 1920 × 1080 · Balanced 58% · MVFG 2× (GPU pace) · Cap 23 · Fullscreen · AF 8× · RT off",
            values: [
                "WINMAC_OUTPUT": "1920x1080",
                "WINMAC_UPSCALER_MODE": nil,
                "WINMAC_FIDELITYFX_METALFX": "temporal",
                // MVFG ran with 0 dropped batches on M5 16 GB; MetalFX FG has the white interior glass bug (B27).
                "WINMAC_FG_MODE": "mvfg2x",
                "WINMAC_FG_PACE_GPU": "1",
                "WINMAC_FPS_CAP": "23",
                "WINMAC_METAL_FULLSCREEN": "1",
                "WINMAC_METAL_DISPLAY_SYNC": "1",
                "WINMAC_METAL_PRESENT_DEPTH": "1",
                "WINMAC_INPUT_POLL_MS": "4",
                "WINMAC_CROWD_DENSITY": nil,
                "WINMAC_TRAFFIC_DENSITY": nil,
                "WINMAC_DRAW_SCALE": nil,
                "WINMAC_METAL_AF_MIN": "8",
                "WINMAC_METAL_AMBIENT_SHADE_UNROLL": "1",
                "WINMAC_PACKET_WINDOW": "1",
            ]
        ),
        QuickPreset(
            id: "quality",
            label: "Quality (Series S)",
            summary: "Series S · 1920 × 1080 · Quality · AF 16× · 250 Hz input · Crowds 70% · Draw 90%",
            values: [
                "WINMAC_OUTPUT": "1920x1080",
                "WINMAC_UPSCALER_MODE": "quality",
                "WINMAC_FIDELITYFX_METALFX": "temporal",
                "WINMAC_FG_MODE": "metalfx",
                "WINMAC_FG_PACE_GPU": nil,
                "WINMAC_FPS_CAP": nil,
                "WINMAC_METAL_DISPLAY_SYNC": "1",
                "WINMAC_METAL_PRESENT_DEPTH": "1",
                "WINMAC_INPUT_POLL_MS": "4",
                "WINMAC_CROWD_DENSITY": "0.7",
                "WINMAC_TRAFFIC_DENSITY": "0.7",
                "WINMAC_DRAW_SCALE": "0.9",
                "WINMAC_METAL_AF_MIN": "16",
                "WINMAC_METAL_AMBIENT_SHADE_UNROLL": "1",
                "WINMAC_PACKET_WINDOW": "1",
            ]
        ),
    ]
}

struct Launcher: View {
    @Environment(\.vodkaTheme) private var theme
    @ObservedObject var s: Session
    @Binding var themeId: String

    @LauncherState private var page = Page.play
    @LauncherState private var settingsTab = SettingsTab.graphics
    @LauncherState private var warn = false
    @LauncherState private var reset = false
    @LauncherState private var search = ""
    @LauncherState private var copied = false
    @LauncherState private var firstVisit = true
    @LauncherState private var confirmClear = false
    @LauncherState private var confirmImport = false
    @LauncherState private var showPalette = false

    static let switches = Bundle.main.url(forResource: "switches", withExtension: "txt")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }?
        .split(separator: "\n").map(String.init) ?? []

    private var missingChecksCount: Int {
        s.checks.filter { !$0.1 }.count
    }

    private var memoryGB: UInt64 {
        ProcessInfo.processInfo.physicalMemory >> 30
    }

    private var pageTitle: String {
        if page == .play {
            if s.running { return "Playing" }
            if s.needsSetup { return "Set up Polarized" }
            return s.settings.exe.isEmpty ? "Play" : "Ready to play"
        }
        return page.rawValue
    }

    private var pageSubtitle: String {
        switch page {
        case .play:
            if s.running { return "Changes here apply the next time you start the game. Press F10 in game to change settings now." }
            return "Apple Silicon · \(memoryGB) GB unified memory · macOS \(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)"
        case .settings:
            return s.running ? "Changes apply on next start. Press F10 in game for live tweaks." : "Series S profile and Metal runtime options."
        case .saves:
            return "Polarized backs up your current saves before every import."
        case .system:
            return "Prerequisites, game paths, and shader cache maintenance."
        case .logs:
            return s.running ? "Live session output." : "Latest session output and launch command."
        }
    }

    private var activePreset: QuickPreset? {
        QuickPreset.all.first { preset in
            preset.values.allSatisfy { key, expected in
                s.settings.values[key] == expected
            }
        }
    }

    private func applyPreset(_ preset: QuickPreset) {
        for (key, value) in preset.values {
            if let value {
                s.settings.values[key] = value
            } else {
                s.settings.values.removeValue(forKey: key)
            }
        }
        if Settings.isConstrainedMemory() {
            s.settings.values["RAYS"] = "0"
            s.settings.values.removeValue(forKey: "WINMAC_CONSOLE")
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            rail
            Rectangle().fill(theme.border).frame(width: 1)
            VStack(spacing: 0) {
                topbar
                Hairline()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        switch page {
                        case .play: playView
                        case .settings: settingsView
                        case .saves: savesView
                        case .system: systemView
                        case .logs: logsView
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 22)
                }
                .id(page)
                Hairline()
                actionBar
            }
            .background(theme.bg)
        }
        .foregroundStyle(theme.fg)
        .background(theme.bg)
        .ignoresSafeArea()
        .onAppear {
            if firstVisit && s.needsSetup { page = .system }
            firstVisit = false
        }
        .alert("Shader warm-up", isPresented: $warn) {
            Button("Cancel", role: .cancel) {}
            Button("Start game") { s.start() }
        } message: { Text(shaderAdvice) }
        .alert("Polarized", isPresented: Binding(get: { s.error != nil }, set: { if !$0 { s.error = nil } })) {
            Button("View logs") { page = .logs }
            Button("OK", role: .cancel) {}
        } message: { Text(s.error ?? "") }
        .alert("Reset all launch options?", isPresented: $reset) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                s.settings = Settings(exe: s.settings.exe, folder: s.settings.folder, profile: s.settings.profile)
            }
        } message: { Text("Your game and profile paths will stay saved. Changes apply on the next start.") }
        .alert("Move shader caches to the Trash?", isPresented: $confirmClear) {
            Button("Cancel", role: .cancel) {}
            Button("Move to Trash", role: .destructive) { s.clearCache() }
        } message: {
            let n = s.cache?.targets.count ?? 0
            Text("\(n) cache folder\(n == 1 ? "" : "s") (\(bytes(s.cache?.totalBytes ?? 0))) go to the Trash, where you can put them back. Saves, settings, the game and unknown folders stay. The next start rebuilds shaders, which can take 10 minutes or more.")
        }
        .alert(s.savePreview?.existing == nil ? "Import these saves?" : "Replace the current saves?", isPresented: $confirmImport) {
            Button("Cancel", role: .cancel) {}
            Button(s.savePreview?.existing == nil ? "Import" : "Back up and replace", role: s.savePreview?.existing == nil ? nil : .destructive) { s.importSaves() }
        } message: {
            if let p = s.savePreview {
                if let old = p.existing {
                    Text("Your current saves for \(p.titleID) (\(old.files) files, \(bytes(old.bytes))) are moved to a new backup folder such as \(p.plannedBackup?.path ?? old.url.path) and then replaced by \(p.stats.files) files from \(p.source.path).")
                } else {
                    Text("\(p.stats.files) files go to \(p.destination.path).")
                }
            }
        }
    }

    // MARK: - Vodka Side Rail

    var rail: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("POLARIZED")
                        .font(.system(size: 15, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(theme.fg)
                    if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                        Text("v\(version)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(theme.fgMuted)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(theme.surface, in: RoundedRectangle(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.border, lineWidth: 1))
                    }
                }
                Text("Metal · Series S")
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.fgMuted)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 18)

            ForEach(Page.allCases, id: \.self) { item in
                let selected = item == page
                Button { page = item } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.icon)
                            .font(.system(size: 13.5, weight: selected ? .semibold : .regular))
                            .frame(width: 18)
                        Text(item.rawValue)
                            .font(.system(size: 13.5, weight: selected ? .semibold : .medium))
                        Spacer()
                        if item == .system && missingChecksCount > 0 {
                            Text("\(missingChecksCount)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(theme.accentFg)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(theme.warn, in: RoundedRectangle(cornerRadius: 4))
                        }
                        if item == .logs && s.running {
                            Circle().fill(theme.ok).frame(width: 7, height: 7)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                    .background(selected ? theme.surface : .clear, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(selected ? theme.borderStrong : .clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .foregroundStyle(selected ? theme.fg : theme.fgMuted)
            }

            Spacer()

            Hairline().padding(.vertical, 8)

            Button { showPalette.toggle() } label: {
                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        swatchDot(theme.bg)
                        swatchDot(theme.surface)
                        swatchDot(theme.accent)
                    }
                    Text(theme.name)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(theme.fg)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.fgMuted)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showPalette, arrowEdge: .trailing) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("THEME PALETTE")
                        .font(.system(size: 10.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(theme.fgMuted)
                        .padding(.bottom, 4)
                    ForEach(VodkaTheme.all) { preset in
                        let active = preset.id == theme.id
                        Button {
                            themeId = preset.id
                            showPalette = false
                        } label: {
                            HStack(spacing: 10) {
                                HStack(spacing: 3) {
                                    swatchDot(preset.bg)
                                    swatchDot(preset.surface)
                                    swatchDot(preset.accent)
                                }
                                Text(preset.name)
                                    .font(.system(size: 13, weight: active ? .semibold : .regular))
                                    .foregroundStyle(theme.fg)
                                Spacer()
                                if active {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(theme.accent)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(active ? theme.surface : .clear, in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
                .frame(width: 210)
                .background(theme.bgElevated)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 40)
        .padding(.bottom, 16)
        .frame(width: 204)
        .background(theme.bgElevated)
    }

    func swatchDot(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 9, height: 9)
            .overlay(Circle().stroke(theme.borderStrong, lineWidth: 0.75))
    }

    // MARK: - Top Bar

    var topbar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(pageTitle)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.fg)
                if !pageSubtitle.isEmpty {
                    Text(pageSubtitle)
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.fgMuted)
                }
            }
            Spacer()
            if page == .settings {
                Button("Reset launch options") { reset = true }
                    .buttonStyle(SecondaryButton())
            } else if page == .system {
                Button("Open folder") { NSWorkspace.shared.open(root) }
                    .buttonStyle(SecondaryButton())
            } else if page == .logs, let log = s.log {
                Button("Show log in Finder") { NSWorkspace.shared.activateFileViewerSelecting([log]) }
                    .buttonStyle(SecondaryButton())
            }
        }
        .padding(.top, 30)
        .padding(.bottom, 14)
        .padding(.horizontal, 28)
        .background(theme.bgElevated)
    }

    // MARK: - Persistent Bottom Action Bar (Vodka pattern)

    var actionBar: some View {
        HStack(spacing: 14) {
            HStack(spacing: 8) {
                Circle()
                    .fill(s.running ? theme.ok : (s.needsSetup ? theme.warn : theme.fgSubtle))
                    .frame(width: 8, height: 8)
                Text(actionBarSummary)
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.fgMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            if !s.settings.exe.isEmpty {
                Button(copied ? "Copied" : "Copy command") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(s.settings.command, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                }
                .buttonStyle(SecondaryButton())
            }
            Button {
                if s.running { page = .logs }
                else if s.needsSetup { page = .system }
                else if s.settings.exe.isEmpty { s.choose("exe") }
                else if let issue = s.settings.problem(root: root) { s.error = issue }
                else { warn = true }
            } label: {
                Label(
                    s.running ? "View logs" : s.needsSetup ? "Set up Polarized" : s.settings.exe.isEmpty ? "Choose .exe" : "Play game",
                    systemImage: s.running ? "terminal" : s.settings.exe.isEmpty ? "folder.fill" : "play.fill"
                )
            }
            .buttonStyle(PrimaryButton())
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 12)
        .background(theme.bgElevated)
    }

    private var actionBarSummary: String {
        let console = Settings.isConstrainedMemory() ? "Series S" : (s.settings.values["WINMAC_CONSOLE"] == "series-x" ? "Series X" : "Series S")
        let output = s.settings.values["WINMAC_OUTPUT"] ?? (Settings.isConstrainedMemory() ? "1920x1080" : "Auto")
        let rays = s.settings.lightingMode == "0" ? "No rays" : (s.settings.lightingMode == "1" ? "HW rays" : "Fill")
        return "\(s.status) · \(console) · \(output) · \(rays)"
    }

    // MARK: - Play Page (Vodka Facts Bar + Quick Graphics Grid)

    var playView: some View {
        VStack(alignment: .leading, spacing: 16) {
            factsBar

            Panel {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("GAME EXECUTABLE")
                            .font(.system(size: 10.5, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(theme.fgMuted)
                        Text(s.settings.exe.isEmpty ? "No game selected" : URL(fileURLWithPath: s.settings.exe).deletingPathExtension().lastPathComponent)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(theme.fg)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(s.settings.exe.isEmpty ? "Select your Xbox Series title .exe to launch with Polarized." : s.settings.exe)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(theme.fgMuted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .help(s.settings.exe)
                    }
                    Spacer()
                    Button(s.settings.exe.isEmpty ? "Choose .exe…" : "Change…") { s.choose("exe") }
                        .buttonStyle(SecondaryButton())
                }
            }

            sectionHeader("Quick graphics")
            Panel {
                // Preset selector row
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Preset").font(.system(size: 13.5, weight: .medium))
                        Text(activePreset?.summary ?? "Custom mix")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.fgMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(QuickPreset.all) { preset in
                            let selected = activePreset?.id == preset.id
                            Button { applyPreset(preset) } label: {
                                Text(preset.label)
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? theme.accentFg : theme.fg)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selected ? theme.accent : theme.surface, in: RoundedRectangle(cornerRadius: 6))
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? theme.accent : theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Hairline()
                optionRows(quick)
                Hairline()
                optionRows([
                    display[1], // Upscaler
                    display[0], // Render quality
                    display[2], // Frame generation
                ])

                switch s.settings.lightingMode {
                case "compute":
                    Hairline()
                    optionRows(compute)
                case "1":
                    Hairline()
                    Label("Replacement shaders on · 64 tracing shaders and 8 helpers", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.ok)
                case "hybrid":
                    Hairline()
                    optionRows(hybrid)
                default:
                    EmptyView()
                }
            }

            Panel {
                HStack {
                    Toggle("Keep session log in bench-logs", isOn: $s.settings.keepLog)
                        .toggleStyle(.switch)
                        .font(.system(size: 13))
                    Spacer()
                    if s.settings.values["WINMAC_SETTINGS_MENU"] != "0" {
                        Label("Press F10 in game for live settings", systemImage: "keyboard")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.fgMuted)
                    }
                }
            }
        }
    }

    var factsBar: some View {
        HStack(spacing: 8) {
            factPill(
                dot: s.settings.exe.isEmpty ? theme.warn : theme.ok,
                label: s.settings.exe.isEmpty ? "Game not set" : "Game ready",
                action: { page = .system }
            )
            factPill(
                dot: missingChecksCount > 0 ? theme.warn : theme.ok,
                label: missingChecksCount > 0 ? "Setup · \(missingChecksCount) pending" : "Components verified",
                action: { page = .system }
            )
            factPill(
                dot: s.settings.values["WINMAC_PREWARM"] == "0" ? theme.fgSubtle : theme.ok,
                label: s.settings.values["WINMAC_PREWARM"] == "0" ? "Prewarm off" : "Shader cache ready",
                action: { page = .settings; settingsTab = .graphics }
            )
            factPill(
                dot: theme.accent,
                label: Settings.isConstrainedMemory() ? "16 GB · Series S · RT off" : "\(memoryGB) GB · Metal",
                action: { page = .settings; settingsTab = .performance }
            )
            Spacer()
        }
    }

    func factPill(dot: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle().fill(dot).frame(width: 7, height: 7)
                Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(theme.fg)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(theme.bgElevated, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Settings Page (Vodka Sub-tabs)

    var settingsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 6) {
                ForEach(SettingsTab.allCases, id: \.self) { tab in
                    let selected = settingsTab == tab
                    Button { settingsTab = tab } label: {
                        Text(tab.rawValue)
                            .font(.system(size: 13, weight: selected ? .semibold : .medium))
                            .foregroundStyle(selected ? theme.accentFg : theme.fgMuted)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selected ? theme.accent : theme.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(selected ? theme.accent : theme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            switch settingsTab {
            case .graphics:
                Panel { optionRows(display) }
            case .world:
                Panel { optionRows(world) }
            case .controls:
                Panel { optionRows(inputOptions) }
                Panel {
                    Text("Click the game window to capture the mouse. F8 or Option + Esc releases it. Left and right clicks act as triggers. Open settings with F10 or the controller’s View and Menu buttons together.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.fgMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            case .performance:
                Panel { optionRows(memoryOptions) }
            case .advanced:
                advancedView
            }
        }
    }

    func sectionHeader(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(1.3)
            .foregroundStyle(theme.fgMuted)
            .padding(.top, 2)
    }

    @ViewBuilder
    func optionRows(_ list: [Option]) -> some View {
        let active = Set(s.settings.active.map(\.id))
        ForEach(list) { opt in
            if opt.id != list.first?.id { Hairline() }
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(opt.name).font(.system(size: 13.5, weight: .medium)).foregroundStyle(theme.fg)
                    let hint = opt.id == "RAYS" ? s.settings.lightingHint : opt.hint
                    if !hint.isEmpty {
                        Text(hint)
                            .font(.system(size: 12))
                            .foregroundStyle(theme.fgMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer()
                Picker(opt.name, selection: Binding<String?>(
                    get: { opt.id == "RAYS" ? s.settings.lightingMode : s.settings.values[opt.id] },
                    set: { selection in
                        s.settings.values[opt.id] = selection
                        if let size = s.settings.values["WINMAC_OUTPUT"],
                           let output = quick.first(where: { $0.id == "WINMAC_OUTPUT" }),
                           !s.settings.allowsChoice(option: output, value: size) {
                            s.settings.values["WINMAC_OUTPUT"] = nil
                        }
                    }
                )) {
                    Text(Settings.defaultLabel(for: opt)).tag(nil as String?)
                    ForEach(opt.choices, id: \.0) { value, label in
                        Text(label).tag(Optional(value)).disabled(!s.settings.allowsChoice(option: opt, value: value))
                    }
                }
                .labelsHidden()
                .frame(width: 185)
                .disabled(!active.contains(opt.id))
            }
            .help(opt.id)
        }
    }

    // MARK: - Saves Page (Dedicated Vodka Tab)

    var savesView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Panel {
                HStack {
                    Text("Import saves from a backup").font(.system(size: 15, weight: .semibold))
                    Spacer()
                    if s.saveBusy {
                        ProgressView().controlSize(.small)
                        Button("Cancel") { s.cancelSaves() }.buttonStyle(SecondaryButton())
                    }
                    Button("Choose backup folder…") { s.chooseSaves() }
                        .buttonStyle(SecondaryButton())
                        .disabled(s.locked || s.importing)
                }
                Text("Choose a folder named with the 8-digit title ID that holds saves, or the saves folder itself. Without a title ID folder, the title ID comes from MicrosoftGame.config in your game folder.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.fgMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if s.locked { lockedNote }
                if let error = s.saveError { problem(error) }
                if let p = s.savePreview {
                    Hairline()
                    detail("Source", p.source.path)
                    detail("Layout", p.layout == .titleFolder ? "Title ID folder with saves" : "saves folder")
                    detail("Title ID", "\(p.titleID) (from \(p.titleIDSource == .gameConfig ? "MicrosoftGame.config" : p.titleIDSource == .explicit ? "your choice" : "folder name"))")
                    detail("Destination", p.destination.path)
                    detail("Contents", "\(p.stats.containers) containers · \(p.stats.files) files · \(bytes(p.stats.bytes))")
                    if let old = p.existing {
                        detail("Current saves", "\(old.files) files · \(bytes(old.bytes))")
                        detail("Backup to", p.plannedBackup?.path ?? "a new saves.backup folder")
                        Text("Importing moves the current saves to that backup folder first, then puts the new saves in place.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(theme.warn)
                    } else {
                        detail("Current saves", "None")
                    }
                    ForEach(p.warnings, id: \.self) { Text($0).font(.callout).foregroundStyle(theme.fgMuted) }
                    Button("Import saves…") { confirmImport = true }
                        .buttonStyle(PrimaryButton())
                        .disabled(s.saveBusy || s.locked)
                } else if s.saveBusy {
                    Text(s.importing ? "Copying and checking saves…" : "Checking every save file…")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.fgMuted)
                }
                if let done = s.saveResult {
                    Hairline()
                    Label("Imported \(done.stats.files) files to \(done.destination.path).", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(theme.ok).textSelection(.enabled)
                    if let backup = done.backup {
                        detail("Previous saves", backup.path)
                        Text("To restore the previous saves: 1. Quit the game. 2. Rename or move the saves folder above out of the way. 3. Rename \(backup.lastPathComponent) to saves. In Terminal:")
                            .font(.system(size: 12.5))
                            .fixedSize(horizontal: false, vertical: true)
                        Text("mv \(Maintenance.shellQuoted(done.destination.path)) \(Maintenance.shellQuoted(done.destination.path + ".imported-" + backup.lastPathComponent.dropFirst("saves.backup-".count)))\nmv -n \(Maintenance.shellQuoted(backup.path)) \(Maintenance.shellQuoted(done.destination.path))")
                            .font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                    }
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([done.destination] + [done.backup].compactMap { $0 }) }
                        .buttonStyle(SecondaryButton())
                }
            }
        }
    }

    // MARK: - System Page

    var systemView: some View {
        VStack(alignment: .leading, spacing: 16) {
            SetupGuide(s: s) { page = .logs }

            sectionHeader("Game files")
            Panel {
                pathRow("Game executable", s.settings.exe, "exe")
                Hairline()
                pathRow("Game folder", s.settings.folder, "folder")
                Hairline()
                pathRow("Optional title profile", s.settings.profile, "toml")
                Text("Choosing an executable sets the game folder to its parent. For nested executables, choose the game’s root folder separately.")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.fgMuted)
            }

            sectionHeader("Shader cache")
            cachePanel

            sectionHeader("Guides & troubleshooting")
            Panel {
                Text("Check installed components above if the game fails to start. For a persistent black window, try disabling Retina resolution under Settings → Graphics.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.fgMuted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button("Mac guide") { openFile("docs/macos.md") }.buttonStyle(SecondaryButton())
                    Button("Tuning guide") { openFile("docs/tuning.md") }.buttonStyle(SecondaryButton())
                    Button("View logs") { page = .logs }.buttonStyle(SecondaryButton())
                }
            }
        }
        .task { if s.cache == nil && s.cacheError == nil && !s.cacheBusy { s.scanCache() } }
    }

    func pathRow(_ label: String, _ value: String, _ kind: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(label).font(.system(size: 13.5, weight: .medium))
                Text(value.isEmpty ? "None selected" : value)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(theme.fgMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(value)
            }
            Spacer()
            if kind == "toml" && !value.isEmpty {
                Button("Clear") { s.settings.profile = "" }.buttonStyle(SecondaryButton())
            }
            Button("Choose…") { s.choose(kind) }.buttonStyle(SecondaryButton())
        }
    }

    var cachePanel: some View {
        Panel {
            HStack {
                Text("Shader and pipeline cache").font(.system(size: 15, weight: .semibold))
                Spacer()
                if s.cacheBusy {
                    ProgressView().controlSize(.small)
                    Button("Cancel") { s.cancelCache() }.buttonStyle(SecondaryButton())
                } else {
                    Button("Refresh") { s.scanCache() }.buttonStyle(SecondaryButton())
                }
            }
            if s.locked { lockedNote }
            if let error = s.cacheError { problem(error) }
            if let c = s.cache {
                detail("Cache folder", c.paths.cacheDir.path)
                detail("Set by", c.paths.cacheSource == .environment ? "Launch option or environment (WINMAC_CACHE_DIR)"
                       : c.paths.cacheSource == .configFile ? "cache_dir in \(c.paths.configFile?.lastPathComponent ?? "winmac.toml")" : "Wine prefix default")
                if let metal = c.paths.metalCacheDir { detail("Metal cache", metal.path) }
                if c.targets.isEmpty {
                    Text("No shader, pipeline, image or Metal caches found. Nothing to clear.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.fgMuted)
                } else {
                    Hairline()
                    ForEach(c.targets, id: \.url) { t in
                        HStack {
                            Text(t.name).font(.system(.callout, design: .monospaced))
                            Spacer()
                            Text("\(t.files) files · \(bytes(t.bytes))")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(theme.fgMuted)
                        }
                    }
                    HStack {
                        Text("Total").bold()
                        Spacer()
                        Text(bytes(c.totalBytes)).bold().font(.system(.body, design: .monospaced))
                    }
                    Text("Clearing moves these \(c.targets.count) folders to the Trash, so you can restore them. Saves, settings, the game and \(c.ignored.isEmpty ? "unknown folders" : "\(c.ignored.count) unknown item\(c.ignored.count == 1 ? "" : "s") in the cache folder") stay where they are.")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.fgMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(c.warnings, id: \.self) { Text($0).font(.callout).foregroundStyle(theme.fgMuted) }
            } else if s.cacheBusy {
                Text(s.clearing ? "Moving cache folders to the Trash…" : "Measuring cache folders…")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.fgMuted)
            }
            Button("Clear cache…") { confirmClear = true }
                .buttonStyle(SecondaryButton())
                .disabled(s.cacheBusy || s.locked || s.cacheError != nil || s.cache?.targets.isEmpty != false)
            if let done = s.cacheCleared {
                Hairline()
                Label("Moved \(done.moved.count) folder\(done.moved.count == 1 ? "" : "s") (\(bytes(done.preview.totalBytes))) to the Trash.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(theme.ok)
                ForEach(done.moved, id: \.destination) { detail($0.source.lastPathComponent, $0.destination.path) }
                Text("To restore: 1. Quit the game. 2. Open the Trash in Finder. 3. Select the folders above and choose File › Put Back. If Put Back is not offered, run these commands in Terminal:")
                    .font(.system(size: 12.5))
                    .fixedSize(horizontal: false, vertical: true)
                Text(done.moved.map(\.restore).joined(separator: "\n"))
                    .font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting(done.moved.map(\.destination)) }
                    .buttonStyle(SecondaryButton())
            }
        }
    }

    // MARK: - Logs Page (Dedicated Vodka Tab)

    var logsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Panel {
                HStack {
                    Text(s.status).font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Toggle("Keep log in bench-logs", isOn: $s.settings.keepLog)
                        .toggleStyle(.switch)
                        .font(.system(size: 12.5))
                }
                Text(s.settingUp ? "Keep Polarized open during setup. When setup completes, return to Play and choose your game." : "Quit from the game menu or close its window. Latest output appears below.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.fgMuted)
                Text(s.output.isEmpty ? "Waiting for output…" : String(s.output.suffix(2400)))
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(theme.fg)
                    .textSelection(.enabled)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.border, lineWidth: 1))
            }

            sectionHeader("Launch command")
            Panel {
                Text(s.settings.command)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(theme.fg)
                    .textSelection(.enabled)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.border, lineWidth: 1))
                Button(copied ? "Copied" : "Copy command") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(s.settings.command, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                }
                .buttonStyle(SecondaryButton())
                .disabled(s.settings.exe.isEmpty)
            }
        }
    }

    // MARK: - Advanced Switches

    var advancedView: some View {
        let managed = Settings.managedKeys
        let known = Set(Self.switches).union(s.settings.extra.keys).subtracting(managed)
        let filtered = known.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }.sorted()
        let custom = search.uppercased()
        return VStack(alignment: .leading, spacing: 12) {
            Panel {
                Text("Extra switches from the launch scripts and guides. Enable a switch to send its value, including an empty value.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.fgMuted)
                HStack {
                    TextField("Search switches", text: $search).textFieldStyle(.roundedBorder)
                    Button("Tuning guide") { openFile("docs/tuning.md") }.buttonStyle(SecondaryButton())
                }
                if filtered.isEmpty {
                    if Settings.validCustomKey(custom) && !managed.contains(custom) {
                        Button("Add " + custom) { s.settings.extra[custom] = "" }.buttonStyle(SecondaryButton())
                    } else {
                        Text("No extra switches found. Use the regular controls for built-in options or type a full WINMAC_ name to add a custom switch.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(theme.fgMuted)
                    }
                }
                if s.settings.lightingMode == "1" {
                    Text("Hardware rays controls the replacement pack and tracing settings. Conflicting switches are dimmed.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.ok)
                }
                LazyVStack(spacing: 10) {
                    ForEach(filtered, id: \.self) { key in
                        HStack {
                            Toggle(key, isOn: Binding(get: { s.settings.extra[key] != nil }, set: { s.settings.extra[key] = $0 ? "" : nil }))
                                .font(.system(.callout, design: .monospaced))
                            Spacer()
                            TextField("Value", text: Binding(get: { s.settings.extra[key] ?? "" }, set: { s.settings.extra[key] = $0 }))
                                .textFieldStyle(.roundedBorder).frame(width: 165).disabled(s.settings.extra[key] == nil)
                        }.disabled(s.settings.ignoredOverrides.contains(key))
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    func bytes(_ count: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(clamping: count), countStyle: .file)
    }

    func problem(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(theme.warn)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    func detail(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 12.5)).foregroundStyle(theme.fgMuted).frame(width: 124, alignment: .leading)
            Text(value).font(.system(size: 12.5, design: .monospaced)).textSelection(.enabled).lineLimit(2).truncationMode(.middle).help(value)
        }
    }

    var lockedNote: some View {
        Text(s.settingUp ? "Setup is running. Cache and save tools unlock when it finishes." : "The game is running. Quit it to clear caches or import saves.")
            .font(.system(size: 12.5))
            .foregroundStyle(theme.warn)
    }

    func openFile(_ name: String) {
        NSWorkspace.shared.open(root.appendingPathComponent(name))
    }
}
