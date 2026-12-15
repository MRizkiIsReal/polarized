import SwiftUI
import UniformTypeIdentifiers

let root = Bundle.main.bundleURL.deletingLastPathComponent()
let fm = FileManager.default
let logs = root.appendingPathComponent("bench-logs")
/// setup.sh installs D3DMetal with this shader converter; the framework folder alone can be a partial copy.
let toolkitFile = "target/wine-cx/lib/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib"
let shaderAdvice = """
The first start can show a black screen for a minute, then run at 1–15 fps for 10 minutes or more. Water, effects and objects may be missing while shaders compile.

Watch “Shaders left” and the ETA in the top left. At zero, quit the game and play again to use the cache. Changes to lighting, resolution or the shader translator can trigger another warm-up.
"""

@MainActor
final class Session: ObservableObject {
    @Published var settings: Settings {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(settings), forKey: "settings") }
    }
    @Published var running = false
    @Published var settingUp = false
    @Published var dmg: URL?
    @Published var status = "Idle"
    @Published var output = ""
    @Published var error: String?
    @Published var log: URL?
    private var task: Process?
    private var temporary = false
    private var timer: Timer?

    // Cache and save maintenance. Each job runs off the main thread; a newer run makes older results stale.
    @Published var cache: CachePreview?
    @Published var cacheCleared: CacheClearResult?
    @Published var cacheError: String?
    @Published var cacheBusy = false
    @Published var saveSource: URL?
    @Published var savePreview: SaveImportPreview?
    @Published var saveResult: SaveImportResult?
    @Published var saveError: String?
    @Published var saveBusy = false
    @Published var clearing = false
    @Published var importing = false
    private var cacheJob: Task<Void, Never>?
    private var saveJob: Task<Void, Never>?
    private var cacheRun = 0
    private var saveRun = 0

    init() {
        var saved = (try? JSONDecoder().decode(Settings.self, from: UserDefaults.standard.data(forKey: "settings") ?? Data())) ?? Settings()
        saved.migrateLegacySettings()
        // Older launchers saved Balanced as an explicit menu choice.
        if saved.values[renderQuality.id] == "balanced" { saved.values[renderQuality.id] = nil }
        settings = saved
    }

    var checks: [(String, Bool)] {
        let list = [
            ("WinMac source folder", "setup.sh"),
            ("Launch scripts", "tools/macos/repro-native.sh"),
            ("CrossOver Wine", "target/wine-cx/bin/wine"),
            ("Game Porting Toolkit components", toolkitFile),
            ("Native Metal bridge (Windows side)", "target/metal/x86_64-windows/winmac_metal.dll"),
            ("Native Metal bridge (macOS side)", "target/metal/x86_64-unix/winmac_metal.so")
        ]
        return list.map { ($0.0, fm.fileExists(atPath: root.appendingPathComponent($0.1).path)) }
    }

    var needsSetup: Bool { checks.contains { !$0.1 } }

    func choose(_ kind: String) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = kind == "folder"
        panel.canChooseFiles = !panel.canChooseDirectories
        if panel.canChooseFiles { panel.allowedContentTypes = [UTType(filenameExtension: kind) ?? .data] }
        guard panel.runModal() == .OK, let url = panel.url?.resolvingSymlinksInPath() else { return }
        switch kind {
        case "dmg": dmg = url
        case "folder": settings.folder = url.path
        case "toml": settings.profile = url.path
        default:
            settings.exe = url.path
            settings.folder = url.deletingLastPathComponent().path
        }
    }

    func refresh() {
        guard let log, let file = try? FileHandle(forReadingFrom: log) else { return }
        defer { try? file.close() }
        guard let end = try? file.seekToEnd() else { return }
        try? file.seek(toOffset: end > 12000 ? end - 12000 : 0)
        if let data = try? file.read(upToCount: 12000) {
            output = String(decoding: data, as: UTF8.self)
        }
    }

    func cleanUp() {
        if temporary, !running, let log { try? fm.removeItem(at: log) }
    }

    func start() {
        guard !running else { return }
        if changing { error = "Wait until the cache clear or save import on System finishes."; return }
        if let issue = settings.problem(root: root) { error = issue; return }
        if checks.contains(where: { !$0.1 }) { error = "Missing components. See System for setup instructions."; return }
        run(settings.process(root: root), setup: false)
    }

    func setup() {
        guard !running, !changing else { return }
        run(Settings.setupProcess(root: root, dmg: dmg), setup: true)
    }

    private func run(_ p: Process, setup: Bool) {
        cleanUp()
        do {
            temporary = !setup && !settings.keepLog
            let dir = temporary ? fm.temporaryDirectory : logs
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            let file = dir.appendingPathComponent("winmac-\(UUID().uuidString).log")
            try Data().write(to: file, options: .withoutOverwriting)
            log = file
            let writer = try FileHandle(forWritingTo: file)
            defer { try? writer.close() }
            p.standardOutput = writer
            p.standardError = writer
            p.standardInput = FileHandle.nullDevice
            p.terminationHandler = { [weak self] proc in
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.timer?.invalidate()
                    self.refresh()
                    self.running = false
                    self.task = nil
                    self.settingUp = false
                    self.status = proc.terminationStatus == 0 ? (setup ? "Setup complete" : "Session ended") : "Exit code \(proc.terminationStatus)"
                    if proc.terminationStatus != 0 { self.error = "WinMac stopped. See Session for details.\n\n" + String(self.output.suffix(450)) }
                }
            }
            try p.run()
            task = p
            output = ""
            running = true
            settingUp = setup
            status = setup ? "Setting up" : "Running"
            timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            }
        } catch { self.error = error.localizedDescription }
    }

    // MARK: Maintenance

    var locked: Bool { running || settingUp }
    /// True while a clear or an import changes files; the game and setup wait for it.
    var changing: Bool { clearing || importing }

    /// The environment the game would start with, so WINMAC_GAME_DIR (the game folder) and any
    /// Advanced path overrides resolve the same cache and data folders as the runtime.
    var maintenanceEnvironment: [String: String] {
        Settings.baseEnvironment.merging(settings.environment) { _, new in new }
    }

    static func describe(_ error: Error) -> String {
        guard let e = error as? MaintenanceError else { return error.localizedDescription }
        return e.kind == .cancelled ? "Cancelled. " + e.message : e.message
    }

    private nonisolated func background<T>(_ work: @escaping @Sendable () throws -> T,
                                           then: @escaping @MainActor (Result<T, Error>) -> Void) -> Task<Void, Never> {
        Task.detached {
            let result = Result(catching: work)
            await then(result)
        }
    }

    func scanCache() {
        guard !clearing else { return }
        cacheJob?.cancel()
        cacheRun += 1
        let run = cacheRun, env = maintenanceEnvironment
        cache = nil
        cacheError = nil
        cacheBusy = true
        cacheJob = background {
            try Maintenance.inspectCache(root: root, environment: env, isCancelled: { Task.isCancelled })
        } then: { [weak self] result in
            guard let self, run == self.cacheRun else { return }
            self.cacheBusy = false
            switch result {
            case .success(let preview): self.cache = preview
            case .failure(let error): self.cacheError = Self.describe(error)
            }
        }
    }

    func clearCache() {
        guard !locked, !cacheBusy, cache?.targets.isEmpty == false else { return }
        cacheRun += 1
        let run = cacheRun, env = maintenanceEnvironment
        cacheError = nil
        cacheCleared = nil
        cacheBusy = true
        clearing = true
        cacheJob = background {
            try Maintenance.clearCache(root: root, environment: env, confirmed: true, mode: .trash,
                                       isCancelled: { Task.isCancelled })
        } then: { [weak self] result in
            guard let self, run == self.cacheRun else { return }
            self.clearing = false
            switch result {
            case .success(let done):
                self.cacheCleared = done
                self.scanCache()
            case .failure(let error):
                self.cacheBusy = false
                self.cacheError = Self.describe(error)
            }
        }
    }

    /// Cancelling a clear puts back what was already moved; the job reports when it has stopped.
    func cancelCache() { cacheJob?.cancel() }

    func chooseSaves() {
        guard !locked, !importing else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Choose a backup folder named with its 8-digit title ID, or the saves folder inside it."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        saveSource = url
        saveResult = nil
        previewSaves()
    }

    func previewSaves() {
        guard let source = saveSource, !importing else { return }
        saveJob?.cancel()
        saveRun += 1
        let run = saveRun, env = maintenanceEnvironment
        savePreview = nil
        saveError = nil
        saveBusy = true
        saveJob = background {
            try Maintenance.inspectSaveImport(source: source, root: root, environment: env, isCancelled: { Task.isCancelled })
        } then: { [weak self] result in
            guard let self, run == self.saveRun else { return }
            self.saveBusy = false
            switch result {
            case .success(let preview): self.savePreview = preview
            case .failure(let error): self.saveError = Self.describe(error)
            }
        }
    }

    func importSaves() {
        guard !locked, !saveBusy, let source = saveSource, let preview = savePreview else { return }
        saveRun += 1
        let run = saveRun, env = maintenanceEnvironment
        // The title ID and overwrite answer are the ones the user confirmed; a change since then fails the import.
        let title = preview.titleID, overwrite = preview.existing != nil
        saveError = nil
        saveResult = nil
        saveBusy = true
        importing = true
        saveJob = background {
            try Maintenance.importSaves(source: source, root: root, environment: env, targetTitleID: title,
                                        overwriteConfirmed: overwrite, isCancelled: { Task.isCancelled })
        } then: { [weak self] result in
            guard let self, run == self.saveRun else { return }
            self.importing = false
            self.saveBusy = false
            switch result {
            case .success(let done):
                self.saveResult = done
                self.savePreview = nil
            case .failure(let error): self.saveError = Self.describe(error)
            }
        }
    }

    func cancelSaves() { saveJob?.cancel() }
}
