import SwiftUI

@main
struct WinMacApp: App {
    @StateObject private var session = Session()
    var body: some Scene {
        Window("Polarized", id: "main") {
            Launcher(s: session)
                .frame(minWidth: 870, minHeight: 640)
                .preferredColorScheme(.dark).tint(mint)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in session.cleanUp() }
        }
        .defaultSize(width: 980, height: 750)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
    }
}

enum Page: String, CaseIterable {
    case play = "Play", graphics = "Graphics", controls = "Controls", performance = "Performance"
    case system = "System", session = "Session", advanced = "Advanced", support = "Support"
    var icon: String {
        switch self {
        case .play: "play.fill"
        case .graphics: "display"
        case .controls: "gamecontroller"
        case .performance: "gauge.with.dots.needle.50percent"
        case .system: "macwindow"
        case .session: "text.alignleft"
        case .advanced: "slider.horizontal.3"
        case .support: "heart"
        }
    }
}

struct Launcher: View {
    @ObservedObject var s: Session
    @LauncherState private var page = Page.play
    @LauncherState private var warn = false
    @LauncherState private var reset = false
    @LauncherState private var search = ""
    @LauncherState private var copied = false
    @LauncherState private var firstVisit = true
    @LauncherState private var confirmClear = false
    @LauncherState private var confirmImport = false
    static let switches = Bundle.main.url(forResource: "switches", withExtension: "txt")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }?
        .split(separator: "\n").map(String.init) ?? []

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: "mountain.2.fill").foregroundStyle(mint)
                    Text("Polarized").bold()
                }.font(.title).padding(.leading, 12).padding(.bottom, 26)
                ForEach(Page.allCases, id: \.self) { item in
                    if item == .support { Spacer() }
                    if item == .system { Divider().padding(.vertical, 12) }
                    Button { page = item } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.icon).frame(width: 22)
                            Text(item.rawValue)
                            Spacer()
                        }.padding(12).contentShape(Rectangle())
                            .background(item == page ? mint.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 10))
                    }.buttonStyle(.plain).foregroundStyle(item == page ? mint : .white.opacity(0.78))
                }
                Divider().padding(.vertical, 12)
                HStack {
                    Label(s.status, systemImage: "circle.fill").foregroundStyle(s.running ? mint : .secondary)
                    Spacer()
                    if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                        Text("v" + version).foregroundStyle(.secondary)
                    }
                }.font(.caption).padding(.horizontal, 12)
            }.padding(.horizontal, 14).padding(.top, 42).padding(.bottom, 24).frame(width: 195).background(slate.opacity(0.6))
            VStack(spacing: 0) {
                HStack {
                    Text(page.rawValue).font(.system(size: 28, weight: .bold))
                    Spacer()
                    if page == .play {
                        Text("\(ProcessInfo.processInfo.physicalMemory >> 30) GB   /   macOS \(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)")
                            .foregroundStyle(.secondary)
                    } else if page != .support && page != .session {
                        Button("Reset launch options") { reset = true }.buttonStyle(.link)
                    }
                }.padding(.top, 36).padding(.horizontal, 32).padding(.bottom, 18)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        switch page {
                        case .play: play
                        case .graphics:
                            options(display)
                            heading("World detail")
                            options(world)
                        case .controls:
                            options(inputOptions)
                            Panel { Text("Click the game window to capture the mouse. F8 or Option + Esc releases it. Left and right clicks act as triggers. Open settings with F10 or the controller’s View and Menu buttons together.") }
                        case .performance: options(memoryOptions)
                        case .system: system
                        case .session: session
                        case .advanced: advanced
                        case .support: support
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.bottom, 28)
                }.id(page)
            }
        }.background(ink).ignoresSafeArea()
        .onAppear {
            if firstVisit && s.needsSetup { page = .system }
            firstVisit = false
        }
        .alert("Shader warm-up", isPresented: $warn) {
            Button("Cancel", role: .cancel) {}
            Button("Start game") { s.start() }
        } message: { Text(shaderAdvice) }
        .alert("Polarized", isPresented: Binding(get: { s.error != nil }, set: { if !$0 { s.error = nil } })) {
            Button("View session") { page = .session }
            Button("OK", role: .cancel) {}
        } message: { Text(s.error ?? "") }
        .alert("Reset all launch options?", isPresented: $reset) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                s.settings = Settings(exe: s.settings.exe, folder: s.settings.folder, profile: s.settings.profile)
            }
        } message: { Text("Your game and profile paths will stay saved. Changes apply on the next start.") }
    }

    func heading(_ text: String) -> some View {
        Text(text.uppercased()).font(.caption.bold()).tracking(1.6).foregroundStyle(.secondary).padding(.top, 5)
    }

    func options(_ list: [Option]) -> some View {
        let active = Set(s.settings.active.map(\.id))
        return Panel {
            ForEach(list) { opt in
                if opt.id != list.first?.id { Divider() }
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(opt.name).fontWeight(.medium)
                        let hint = opt.id == "RAYS" ? s.settings.lightingHint : opt.hint
                        if !hint.isEmpty { Text(hint).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                    }
                    Spacer()
                    Picker(opt.name, selection: Binding<String?>(
                        get: { opt.id == "RAYS" ? s.settings.lightingMode : s.settings.values[opt.id] }, set: { selection in
                            s.settings.values[opt.id] = selection
                            if let size = s.settings.values["WINMAC_OUTPUT"], let output = quick.first(where: { $0.id == "WINMAC_OUTPUT" }),
                               !s.settings.allowsChoice(option: output, value: size) {
                                s.settings.values["WINMAC_OUTPUT"] = nil
                            }
                        }
                    )) {
                        Text(Settings.defaultLabel(for: opt)).tag(nil as String?)
                        ForEach(opt.choices, id: \.0) { value, label in
                            Text(label).tag(Optional(value)).disabled(!s.settings.allowsChoice(option: opt, value: value))
                        }
                    }.labelsHidden().frame(width: 175).disabled(!active.contains(opt.id))
                }.help(opt.id)
            }
        }
    }

    var play: some View {
        Group {
            VStack(alignment: .leading, spacing: 12) {
                Text("LOCAL GAME").tracking(1.8).font(.caption.bold()).foregroundStyle(mint)
                Text(s.settings.exe.isEmpty ? "Choose your game" : URL(fileURLWithPath: s.settings.exe).deletingPathExtension().lastPathComponent)
                    .font(.system(size: 27, weight: .bold)).lineLimit(1).truncationMode(.middle)
                HStack(spacing: 16) {
                    Button {
                        if s.running { page = .session }
                        else if s.needsSetup { page = .system }
                        else if s.settings.exe.isEmpty { s.choose("exe") }
                        else if let issue = s.settings.problem(root: root) { s.error = issue }
                        else { warn = true }
                    } label: {
                        Label(s.running ? "View session" : s.needsSetup ? "Set up Polarized" : s.settings.exe.isEmpty ? "Choose .exe" : "Play game",
                              systemImage: s.running ? "waveform" : s.settings.exe.isEmpty ? "folder.fill" : "play.fill")
                    }.buttonStyle(Primary())
                    if !s.settings.exe.isEmpty { Button("Change game") { s.choose("exe") }.buttonStyle(.plain) }
                }.padding(.top, 6)
            }.padding(26).frame(maxWidth: .infinity, alignment: .leading).background(Skyline()).clipShape(RoundedRectangle(cornerRadius: 18))
            if s.settings.values["WINMAC_SETTINGS_MENU"] != "0" {
                Label("Press F10 (or fn + F10) in game to change quick settings.", systemImage: "keyboard")
                    .foregroundStyle(mint)
            }
            heading("Launch options")
            options(quick)
            switch s.settings.lightingMode {
            case "compute": options(compute)
            case "1":
                Label("Replacement shaders on · 64 tracing shaders and 8 helpers", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(mint)
                if s.settings.ignoredOverrides.contains(where: { s.settings.extra[$0] != nil }) {
                    Text("Hardware rays ignores conflicting Advanced overrides for tracing and replacement shaders.").foregroundStyle(.secondary)
                }
            case "hybrid": options(hybrid)
            default: EmptyView()
            }
            Toggle("Keep session log in bench-logs", isOn: $s.settings.keepLog).toggleStyle(.switch)
            Text("Changes save automatically for your next start. Default uses WinMac’s scripts and saved game settings.").foregroundStyle(.secondary)
        }
    }

    func path(_ label: String, _ value: String, _ kind: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(label).bold()
                Text(value.isEmpty ? "None selected" : value).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle).help(value)
            }
            Spacer()
            if kind == "toml" && !value.isEmpty { Button("Clear") { s.settings.profile = "" } }
            Button("Choose…") { s.choose(kind) }
        }
    }

    var system: some View {
        // A VStack, not a Group: modifiers on a Group repeat for every child.
        VStack(alignment: .leading, spacing: 16) {
            SetupGuide(s: s) { page = .session }
            heading("Game files")
            Panel {
                path("Game executable", s.settings.exe, "exe")
                path("Game folder", s.settings.folder, "folder")
                path("Optional title profile", s.settings.profile, "toml")
                Text("Choosing an executable sets the game folder to its parent. For nested executables, choose the game’s root folder separately.").foregroundStyle(.secondary)
            }
            heading("Shader cache")
            cachePanel
            heading("Import save data")
            savePanel
        }
        .task { if s.cache == nil && s.cacheError == nil && !s.cacheBusy { s.scanCache() } }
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

    func bytes(_ count: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(clamping: count), countStyle: .file)
    }

    func problem(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
    }

    func detail(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary).frame(width: 130, alignment: .leading)
            Text(value).textSelection(.enabled).lineLimit(2).truncationMode(.middle).help(value)
        }
    }

    var lockedNote: some View {
        Text(s.settingUp ? "Setup is running. Cache and save tools unlock when it finishes." : "The game is running. Quit it to clear caches or import saves.")
            .foregroundStyle(.orange)
    }

    var cachePanel: some View {
        Panel {
            HStack {
                Text("Shader and pipeline cache").font(.headline)
                Spacer()
                if s.cacheBusy {
                    ProgressView().controlSize(.small)
                    Button("Cancel") { s.cancelCache() }
                } else {
                    Button("Refresh") { s.scanCache() }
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
                    Text("No shader, pipeline, image or Metal caches found. Nothing to clear.").foregroundStyle(.secondary)
                } else {
                    Divider()
                    ForEach(c.targets, id: \.url) { t in
                        HStack {
                            Text(t.name).font(.system(.body, design: .monospaced))
                            Spacer()
                            Text("\(t.files) files · \(bytes(t.bytes))").foregroundStyle(.secondary)
                        }
                    }
                    HStack {
                        Text("Total").bold()
                        Spacer()
                        Text(bytes(c.totalBytes)).bold()
                    }
                    Text("Clearing moves these \(c.targets.count) folders to the Trash, so you can restore them. Saves, settings, the game and \(c.ignored.isEmpty ? "unknown folders" : "\(c.ignored.count) unknown item\(c.ignored.count == 1 ? "" : "s") in the cache folder") stay where they are.")
                        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                ForEach(c.warnings, id: \.self) { Text($0).font(.callout).foregroundStyle(.secondary) }
            } else if s.cacheBusy {
                Text(s.clearing ? "Moving cache folders to the Trash…" : "Measuring cache folders…").foregroundStyle(.secondary)
            }
            Button("Clear cache…") { confirmClear = true }
                .disabled(s.cacheBusy || s.locked || s.cacheError != nil || s.cache?.targets.isEmpty != false)
            if let done = s.cacheCleared {
                Divider()
                Label("Moved \(done.moved.count) folder\(done.moved.count == 1 ? "" : "s") (\(bytes(done.preview.totalBytes))) to the Trash.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(mint)
                ForEach(done.moved, id: \.destination) { detail($0.source.lastPathComponent, $0.destination.path) }
                Text("To restore: 1. Quit the game. 2. Open the Trash in Finder. 3. Select the folders above and choose File › Put Back. If Put Back is not offered, run these commands in Terminal:")
                    .fixedSize(horizontal: false, vertical: true)
                Text(done.moved.map(\.restore).joined(separator: "\n"))
                    .font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting(done.moved.map(\.destination)) }
            }
        }
    }

    var savePanel: some View {
        Panel {
            HStack {
                Text("Copy saves from a backup").font(.headline)
                Spacer()
                if s.saveBusy {
                    ProgressView().controlSize(.small)
                    Button("Cancel") { s.cancelSaves() }
                }
                Button("Choose backup folder…") { s.chooseSaves() }.disabled(s.locked || s.importing)
            }
            Text("Choose a folder named with the 8-digit title ID that holds saves, or the saves folder itself. Without a title ID folder, the title ID comes from MicrosoftGame.config in your game folder.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if s.locked { lockedNote }
            if let error = s.saveError { problem(error) }
            if let p = s.savePreview {
                detail("Source", p.source.path)
                detail("Layout", p.layout == .titleFolder ? "Title ID folder with saves" : "saves folder")
                detail("Title ID", "\(p.titleID) (from \(p.titleIDSource == .gameConfig ? "MicrosoftGame.config" : p.titleIDSource == .explicit ? "your choice" : "folder name"))")
                detail("Destination", p.destination.path)
                detail("Contents", "\(p.stats.containers) containers · \(p.stats.files) files · \(bytes(p.stats.bytes))")
                if let old = p.existing {
                    detail("Current saves", "\(old.files) files · \(bytes(old.bytes))")
                    detail("Backup to", p.plannedBackup?.path ?? "a new saves.backup folder")
                    Text("Importing moves the current saves to that backup folder first, then puts the new saves in place.").foregroundStyle(.orange)
                } else {
                    detail("Current saves", "None")
                }
                ForEach(p.warnings, id: \.self) { Text($0).font(.callout).foregroundStyle(.secondary) }
                Button("Import saves…") { confirmImport = true }
                    .disabled(s.saveBusy || s.locked)
            } else if s.saveBusy {
                Text(s.importing ? "Copying and checking saves…" : "Checking every save file…").foregroundStyle(.secondary)
            }
            if let done = s.saveResult {
                Divider()
                Label("Imported \(done.stats.files) files to \(done.destination.path).", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(mint).textSelection(.enabled)
                if let backup = done.backup {
                    detail("Previous saves", backup.path)
                    Text("To restore the previous saves: 1. Quit the game. 2. Rename or move the saves folder above out of the way. 3. Rename \(backup.lastPathComponent) to saves. In Terminal:")
                        .fixedSize(horizontal: false, vertical: true)
                    Text("mv \(Maintenance.shellQuoted(done.destination.path)) \(Maintenance.shellQuoted(done.destination.path + ".imported-" + backup.lastPathComponent.dropFirst("saves.backup-".count)))\nmv -n \(Maintenance.shellQuoted(backup.path)) \(Maintenance.shellQuoted(done.destination.path))")
                        .font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                }
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([done.destination] + [done.backup].compactMap { $0 }) }
            }
        }
    }

    func openFile(_ name: String) {
        NSWorkspace.shared.open(root.appendingPathComponent(name))
    }

    var session: some View {
        Group {
            Panel {
                HStack {
                    Text(s.status).font(.title3.bold())
                    Spacer()
                    if let log = s.log {
                        Button("Show log in Finder") { NSWorkspace.shared.activateFileViewerSelecting([log]) }
                    }
                }
                Text(s.settingUp ? "Keep Polarized open during setup. When setup completes, return to Play and choose your game." : "Quit from the game menu or close its window. The latest output appears below.").foregroundStyle(.secondary)
                Text(s.output.isEmpty ? "Waiting for output…" : String(s.output.suffix(1600)))
                    .font(.system(.caption, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }
            heading("Next launch from the WinMac folder")
            Panel {
                Text(s.settings.command).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                Button(copied ? "Copied" : "Copy command") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(s.settings.command, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                }.disabled(s.settings.exe.isEmpty)
            }
        }
    }

    var advanced: some View {
        let managed = Settings.managedKeys
        let known = Set(Self.switches).union(s.settings.extra.keys).subtracting(managed)
        let filtered = known.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }.sorted()
        let custom = search.uppercased()
        return Group {
            Text("Extra switches from the launch scripts and guides. Enable a switch to send its value, including an empty value.").foregroundStyle(.secondary)
            HStack {
                TextField("Search switches", text: $search).textFieldStyle(.roundedBorder)
                Button("Tuning guide") { openFile("docs/tuning.md") }
            }
            if filtered.isEmpty {
                if Settings.validCustomKey(custom) && !managed.contains(custom) {
                    Button("Add " + custom) { s.settings.extra[custom] = "" }
                } else {
                    Text("No extra switches found. Use the regular controls for built-in options or type a full WINMAC_ name to add a custom switch.").foregroundStyle(.secondary)
                }
            }
            if s.settings.lightingMode == "1" {
                Text("Hardware rays controls the replacement pack and tracing settings. Conflicting switches are dimmed.").foregroundStyle(mint)
            }
            LazyVStack(spacing: 12) {
                ForEach(filtered, id: \.self) { key in
                    HStack {
                        Toggle(key, isOn: Binding(get: { s.settings.extra[key] != nil }, set: { s.settings.extra[key] = $0 ? "" : nil }))
                            .font(.system(.callout, design: .monospaced))
                        Spacer()
                        TextField("Value", text: Binding(get: { s.settings.extra[key] ?? "" }, set: { s.settings.extra[key] = $0 }))
                            .textFieldStyle(.roundedBorder).frame(width: 155).disabled(s.settings.extra[key] == nil)
                    }.disabled(s.settings.ignoredOverrides.contains(key))
                }
            }
        }
    }

    var support: some View {
        Group {
            Panel {
                Label("Support WinMac", systemImage: "heart.fill").font(.title2.bold()).foregroundStyle(mint)
                Text("If WinMac helps you play on your Mac, you can support Sahib’s work on the launcher and compatibility layer.")
                Link(destination: URL(string: "https://ko-fi.com/sahib453")!) {
                    Label("Support on Ko-fi", systemImage: "cup.and.saucer.fill")
                }.buttonStyle(Primary())
                Divider()
                Link(destination: URL(string: "https://github.com/sahib453/WinMac")!) {
                    Label("WinMac on GitHub · Sponsor the project ↗", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                Link(destination: URL(string: "https://www.youtube.com/@SahibNub")!) {
                    Label("SahibNub on YouTube ↗", systemImage: "play.rectangle.fill")
                }
            }
            heading("First start")
            Panel { Text(shaderAdvice).lineSpacing(3).fixedSize(horizontal: false, vertical: true) }
            heading("Troubleshooting")
            Panel {
                Text("Check System for missing components. For a persistent black window, try disabling Retina resolution under Graphics. Keep a session log on Play to investigate crashes.")
                HStack {
                    Button("Mac guide") { openFile("docs/macos.md") }
                    Button("Tuning guide") { openFile("docs/tuning.md") }
                    Button("View session") { page = .session }
                }
            }
        }
    }
}
