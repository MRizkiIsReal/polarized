// Cache cleanup and WinMac save import for the macOS launcher. Foundation only.
// Every path rule mirrors the runtime at 6feb802; the function comments name the source.
// Tests: swiftc tools/macos/{launcher,tests}/Maintenance.swift -o target/test-maintenance && target/test-maintenance
import Foundation

// MARK: - Errors

public struct MaintenanceError: Error, CustomStringConvertible {
    public enum Kind: Equatable {
        /// A config file, an environment value or a path that cannot be read or mapped.
        case config
        /// More than one Wine user could own the files.
        case ambiguous
        /// A symbolic link, a `..` component or a path that overlaps something it must not.
        case unsafePath
        /// A save folder that WinMac would not load as it is.
        case invalidSave
        /// The caller did not confirm a change.
        case notConfirmed
        case cancelled
        case io
    }

    public let kind: Kind
    public let message: String

    public init(_ kind: Kind, _ message: String) {
        self.kind = kind
        self.message = message
    }

    public var description: String { "\(kind): \(message)" }
}

// MARK: - Resolved paths

public enum PathSource: String {
    case environment, configFile, wineDefault
}

public struct MaintenancePaths {
    public let root: URL
    /// The config file that was read (`WINMAC_CONFIG`, else `<root>/winmac.toml`), if any.
    public let configFile: URL?
    public let wineprefix: URL
    /// The Wine user under `drive_c/users`, when a default location needed it.
    public let wineUser: String?
    /// `WINMAC_GAME_DIR` or `[paths].game_dir`, when it maps to a macOS folder.
    public let gameDir: URL?
    public let cacheDir: URL
    public let cacheSource: PathSource
    public let dataDir: URL
    public let dataSource: PathSource
    /// The Metal bridge's own cache root when it differs from `cacheDir`.
    public let metalCacheDir: URL?
    public let warnings: [String]
    /// A game_dir that maps to no macOS folder: overlap with it cannot be checked.
    let unmappedGameDir: String?
}

// MARK: - Cache types

public enum CacheKind: String {
    case shaders, pipelines, images, metal
}

public struct CacheTarget {
    public let name: String
    public let kind: CacheKind
    public let url: URL
    public let bytes: UInt64
    public let files: Int
}

public struct CachePreview {
    public let paths: MaintenancePaths
    public let targets: [CacheTarget]
    /// Entries left alone: anything not a recognized derived cache folder.
    public let ignored: [URL]
    public let totalBytes: UInt64
    public let warnings: [String]
}

public enum CacheRemovalMode {
    /// `FileManager.trashItem`, restorable from the Finder.
    case trash
    /// A new `winmac-cache-<timestamp>-<id>` folder inside `directory`.
    case backup(directory: URL)
}

public struct MovedItem {
    public let source: URL
    public let destination: URL
    /// A shell command that puts the item back.
    public let restore: String
}

public struct CacheClearResult {
    public let preview: CachePreview
    public let moved: [MovedItem]
    /// The backup run folder (`.backup` mode only).
    public let backupDirectory: URL?
}

// MARK: - Save import types

public enum SaveLayout: String {
    /// `<TITLEID>/saves/...`, as WinMac keeps it under `data_dir`.
    case titleFolder
    /// The `saves` folder itself.
    case savesFolder
}

public enum TitleIDSource: String {
    case folderName, parentFolder, gameConfig, explicit
}

public struct SaveStats: Equatable {
    public let containers: Int
    public let files: Int
    public let bytes: UInt64
}

public struct ExistingSaves {
    public let url: URL
    public let files: Int
    public let bytes: UInt64
}

public struct SaveImportPreview {
    public let paths: MaintenancePaths
    /// The `saves` folder that is copied.
    public let source: URL
    public let layout: SaveLayout
    public let titleID: String
    public let titleIDSource: TitleIDSource
    /// `<data_dir>/<TITLEID>/saves`.
    public let destination: URL
    public let stats: SaveStats
    public let existing: ExistingSaves?
    /// Where existing saves would go; the import picks a new name if this one is taken by then.
    public let plannedBackup: URL?
    public let warnings: [String]
}

public struct SaveImportResult {
    public let destination: URL
    /// The previous saves, moved aside (nil when there were none).
    public let backup: URL?
    public let stats: SaveStats
    public let restore: String?
}

// MARK: - API

public enum Maintenance {
    static let cacheFolders: Set<String> = ["shaders", "pipelines", "images"]

    /// `<YYYYMMDD-HHmmss>-<8 hex>`: the suffix of backup names.
    public static func uniqueSuffix() -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyyMMdd-HHmmss"
        return format.string(from: Date()) + "-" + UUID().uuidString.prefix(8).lowercased()
    }

    // MARK: Path resolution

    /// Where the runtime reads and writes, as `winmac.sh` starts it from `root`.
    /// config.rs `Config::load`/`resolve`, winmac.sh:90 (WINEPREFIX), metal-bridge.sh:114-126.
    public static func resolvePaths(
        root: URL,
        environment env: [String: String] = ProcessInfo.processInfo.environment
    ) throws -> MaintenancePaths {
        let rootPath = try canonical(root.path, "repository root")
        func value(_ key: String) -> String? { env[key].flatMap { $0.isEmpty ? nil : $0 } }
        var warnings: [String] = []

        let prefix = try value("WINEPREFIX").map { p in
            try canonical(p.hasPrefix("/") ? p : rootPath + "/" + p, "WINEPREFIX")
        } ?? rootPath + "/target/wineprefix-play"
        try checkNoLinks(prefix, "Wine prefix")

        // An explicit WINMAC_CONFIG that is missing is an error, never a fallback.
        var configFile: String?
        if let c = value("WINMAC_CONFIG") {
            let p = try isRelative(c) ? canonical(rootPath + "/" + c, "WINMAC_CONFIG") : mapWine(c, prefix: prefix, "WINMAC_CONFIG")
            try checkNoLinks(p, "WINMAC_CONFIG")
            guard FS.info(p)?.type == S_IFREG else {
                throw MaintenanceError(.config, "WINMAC_CONFIG points at \(p), which does not exist or is not a file")
            }
            configFile = p
        } else if let info = FS.info(rootPath + "/winmac.toml") {
            guard info.type == S_IFREG else {
                throw MaintenanceError(.unsafePath, "\(rootPath)/winmac.toml is not a regular file")
            }
            configFile = rootPath + "/winmac.toml"
        }
        var file: [String: String] = [:]
        if let configFile {
            guard let data = FileManager.default.contents(atPath: configFile),
                  let text = String(data: data, encoding: .utf8) else {
                throw MaintenanceError(.config, "cannot read \(configFile) as UTF-8")
            }
            file = try parsePathsTOML(text, source: configFile)
        }

        let home = try canonical(value("HOME") ?? NSHomeDirectory(), "HOME")

        // The example's game_dir is a Windows drive Wine has no folder for: resolving and
        // previewing go on with a warning, but every write refuses (requireGameChecked).
        var gameDir: String?
        var unmappedGameDir: String?
        if let g = value("WINMAC_GAME_DIR") ?? file["game_dir"] {
            do {
                gameDir = try mapWine(g, prefix: prefix, "game_dir")
            } catch let e as MaintenanceError where e.kind == .config {
                unmappedGameDir = g
                warnings.append("game_dir is ignored: \(e.message); clearing, importing and restoring stay off until it maps to a macOS folder")
            }
        }

        var user: String?
        func wineDefault(_ name: String) throws -> String {
            if user == nil { user = try wineUser(prefix: prefix) }
            return "\(prefix)/drive_c/users/\(user!)/AppData/Local/winmac/\(name)"
        }
        func pick(_ key: String, _ field: String) throws -> (String, PathSource) {
            if let v = value(key) { return (try mapWine(v, prefix: prefix, key), .environment) }
            if let v = file[field] { return (try mapWine(v, prefix: prefix, field), .configFile) }
            return (try wineDefault(field == "cache_dir" ? "cache" : "data"), .wineDefault)
        }
        let (cache, cacheSource) = try pick("WINMAC_CACHE_DIR", "cache_dir")
        let (data, dataSource) = try pick("WINMAC_DATA_DIR", "data_dir")

        // metal-bridge.sh: WINMAC_METAL_CACHE, else WINMAC_CACHE_DIR; only Z:\ or / values.
        var metal: String?
        if let raw = value("WINMAC_METAL_CACHE") ?? value("WINMAC_CACHE_DIR") {
            var s = Substring(raw)
            if s.hasPrefix("Z:") || s.hasPrefix("z:") { s = s.dropFirst(2) }
            let posix = s.replacingOccurrences(of: "\\", with: "/")
            if posix.hasPrefix("/") {
                let m = try canonical(posix, "WINMAC_METAL_CACHE")
                if m != cache { metal = m }
            } else if value("WINMAC_METAL_CACHE") != nil {
                warnings.append("WINMAC_METAL_CACHE=\(raw) is not a folder the Metal bridge uses; ignored")
            }
        }

        let guardContext = GuardContext(root: rootPath, home: home, prefix: prefix, game: gameDir)
        try guardManaged(cache, "cache_dir", guardContext)
        try guardManaged(data, "data_dir", guardContext)
        if overlaps(cache, data) {
            throw MaintenanceError(.unsafePath, "cache_dir \(cache) and data_dir \(data) overlap: clearing the cache would reach saves")
        }
        if let metal {
            try guardManaged(metal, "Metal cache", guardContext)
            if overlaps(metal, data) {
                throw MaintenanceError(.unsafePath, "the Metal cache \(metal) overlaps data_dir \(data)")
            }
        }

        let url = { (p: String) in URL(fileURLWithPath: p, isDirectory: true) }
        return MaintenancePaths(
            root: url(rootPath), configFile: configFile.map { URL(fileURLWithPath: $0) },
            wineprefix: url(prefix), wineUser: user, gameDir: gameDir.map(url),
            cacheDir: url(cache), cacheSource: cacheSource, dataDir: url(data), dataSource: dataSource,
            metalCacheDir: metal.map(url), warnings: warnings, unmappedGameDir: unmappedGameDir)
    }

    /// Writes need the game-folder overlap check; an unmapped game_dir makes it impossible.
    static func requireGameChecked(_ paths: MaintenancePaths) throws {
        if let g = paths.unmappedGameDir {
            throw MaintenanceError(.unsafePath, "game_dir \(g) maps to no macOS folder, so overlap with the game cannot be checked; set WINMAC_GAME_DIR to a Z:\\ or / path, or remove game_dir")
        }
    }

    // MARK: Cache

    /// The derived cache folders a clear would move, without touching anything.
    public static func inspectCache(
        root: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        isCancelled: () -> Bool = { false }
    ) throws -> CachePreview {
        let paths = try resolvePaths(root: root, environment: environment)
        var targets: [CacheTarget] = []
        var ignored: [URL] = []
        var warnings = paths.warnings
        func scan(_ dir: String, metalOnly: Bool) throws {
            guard let info = FS.info(dir) else {
                warnings.append("\(dir) does not exist: nothing to clear there")
                return
            }
            guard info.type == S_IFDIR else { throw MaintenanceError(.unsafePath, "\(dir) is not a folder") }
            for name in try FS.list(dir) {
                if isCancelled() { throw cancelled }
                let p = dir + "/" + name
                let kind: CacheKind? = isMetalCacheName(name) ? .metal
                    : (!metalOnly && cacheFolders.contains(name) ? CacheKind(rawValue: name) : nil)
                guard let kind, let entry = FS.info(p) else {
                    ignored.append(URL(fileURLWithPath: p))
                    continue
                }
                if entry.type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(p) is a symbolic link") }
                guard entry.type == S_IFDIR else {
                    ignored.append(URL(fileURLWithPath: p))
                    warnings.append("\(p) is not a folder; left alone")
                    continue
                }
                var bytes: UInt64 = 0
                var files = 0
                try walk(p, isCancelled) { q, type, size in
                    if type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(q) is a symbolic link") }
                    if type != S_IFDIR { files += 1 }
                    if type == S_IFREG { bytes += size }
                }
                targets.append(CacheTarget(name: name, kind: kind, url: URL(fileURLWithPath: p, isDirectory: true),
                                           bytes: bytes, files: files))
            }
        }
        try scan(paths.cacheDir.path, metalOnly: false)
        if let metal = paths.metalCacheDir { try scan(metal.path, metalOnly: true) }
        return CachePreview(paths: paths, targets: targets, ignored: ignored,
                            totalBytes: targets.reduce(0) { $0 + $1.bytes }, warnings: warnings)
    }

    /// Moves the recognized cache folders to the Trash or a backup folder; never deletes.
    public static func clearCache(
        root: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        confirmed: Bool,
        mode: CacheRemovalMode,
        isCancelled: () -> Bool = { false },
        nameSuffix: () -> String = uniqueSuffix
    ) throws -> CacheClearResult {
        guard confirmed else { throw MaintenanceError(.notConfirmed, "clearing the cache needs confirmed: true") }
        let preview = try inspectCache(root: root, environment: environment, isCancelled: isCancelled)
        let paths = preview.paths
        try requireGameChecked(paths)
        var run: String?
        if case .backup(let directory) = mode, !preview.targets.isEmpty {
            let dir = try canonical(directory.path, "backup directory")
            try checkNoLinks(dir, "backup directory")
            for kept in [paths.cacheDir, paths.dataDir] + [paths.metalCacheDir].compactMap({ $0 })
            where within(dir, kept.path) {
                throw MaintenanceError(.unsafePath, "backup directory \(dir) is inside \(kept.path)")
            }
            try FS.createDirectories(dir)
            try checkNoLinks(dir, "backup directory")
            run = try FS.makeUniqueDirectory(prefix: dir + "/winmac-cache-", nameSuffix)
        }
        var moved: [MovedItem] = []
        do {
            for target in preview.targets {
                if isCancelled() { throw cancelled }
                let p = target.url.path
                // Again right before the move: nothing may have turned into a link since the preview.
                try checkNoLinks(p, "cache folder")
                guard FS.info(p)?.type == S_IFDIR else {
                    throw MaintenanceError(.unsafePath, "\(p) changed since the preview")
                }
                try walk(p, isCancelled) { q, type, _ in
                    if type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(q) is a symbolic link") }
                }
                let destination: URL
                if let run {
                    let fromCache = (p as NSString).deletingLastPathComponent == paths.cacheDir.path
                    let sub = run + (fromCache ? "/cache" : "/metal")
                    try FS.createDirectories(sub)
                    try FS.move(p, sub + "/" + target.name)
                    destination = URL(fileURLWithPath: sub + "/" + target.name, isDirectory: true)
                } else {
                    var out: NSURL?
                    do {
                        try FileManager.default.trashItem(at: target.url, resultingItemURL: &out)
                    } catch {
                        throw MaintenanceError(.io, "cannot move \(p) to the Trash: \(error.localizedDescription)")
                    }
                    guard let out = out as URL? else {
                        throw MaintenanceError(.io, "\(p) went to the Trash, which did not say where")
                    }
                    destination = out
                }
                moved.append(MovedItem(source: target.url, destination: destination,
                                       restore: "mv -n \(shellQuoted(destination.path)) \(shellQuoted(p))"))
            }
        } catch {
            var notRestored: [String] = []
            for item in moved.reversed() {
                do { try FS.move(item.destination.path, item.source.path) } catch { notRestored.append(item.restore) }
            }
            let e = error as? MaintenanceError ?? MaintenanceError(.io, "\(error)")
            let tail = notRestored.isEmpty ? " (folders already moved were put back)"
                : " (could not put back; run: \(notRestored.joined(separator: "; ")))"
            throw MaintenanceError(e.kind, e.message + tail)
        }
        return CacheClearResult(preview: preview, moved: moved, backupDirectory: run.map { URL(fileURLWithPath: $0) })
    }

    /// Puts cleared cache folders back where they were.
    public static func restoreCacheBackup(_ items: [MovedItem]) throws {
        var plan: [(String, String)] = []
        for item in items {
            let source = try canonical(item.source.path, "cache folder")
            let backup = try canonical(item.destination.path, "cache backup")
            let name = (source as NSString).lastPathComponent
            guard cacheFolders.contains(name) || isMetalCacheName(name) else {
                throw MaintenanceError(.unsafePath, "\(source) is not a cache folder WinMac makes")
            }
            try checkNoLinks(source, "cache folder")
            try checkNoLinks(backup, "cache backup")
            guard FS.info(source) == nil else {
                throw MaintenanceError(.unsafePath, "\(source) exists again; move it away before restoring")
            }
            guard FS.info((source as NSString).deletingLastPathComponent)?.type == S_IFDIR else {
                throw MaintenanceError(.io, "the cache folder of \(source) is gone")
            }
            guard FS.info(backup)?.type == S_IFDIR else { throw MaintenanceError(.io, "backup \(backup) is missing") }
            plan.append((backup, source))
        }
        for (backup, source) in plan { try FS.move(backup, source) }
    }

    // MARK: Save import

    /// What importing `source` would do, after checking every file in it.
    public static func inspectSaveImport(
        source: URL,
        root: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        targetTitleID: String? = nil,
        isCancelled: () -> Bool = { false },
        nameSuffix: () -> String = uniqueSuffix
    ) throws -> SaveImportPreview {
        let paths = try resolvePaths(root: root, environment: environment)
        var warnings = paths.warnings
        let src = try canonical(source.path, "save source")
        try checkNoLinks(src, "save source")
        guard FS.info(src)?.type == S_IFDIR else { throw MaintenanceError(.invalidSave, "\(src) is not a folder") }
        let explicit = try targetTitleID.map { id -> String in
            guard isHex(id, 8) else { throw MaintenanceError(.invalidSave, "title id \(id) is not 8 hex digits") }
            return id.uppercased()
        }

        let name = (src as NSString).lastPathComponent
        let parent = (src as NSString).deletingLastPathComponent
        let layout: SaveLayout
        let saves: String
        var found: (String, TitleIDSource)?
        if isHex(name, 8) {
            layout = .titleFolder
            saves = src + "/saves"
            found = (name.uppercased(), .folderName)
            let other = try FS.list(src).filter { $0 != "saves" }
            if !other.isEmpty { warnings.append("only saves/ is imported; left out: \(other.joined(separator: ", "))") }
        } else if name == "saves" {
            layout = .savesFolder
            saves = src
            let parentName = (parent as NSString).lastPathComponent
            if isHex(parentName, 8) {
                found = (parentName.uppercased(), .parentFolder)
            } else if let game = paths.gameDir, let id = try titleIDFromGame(game.path) {
                found = (id, .gameConfig)
            }
        } else {
            throw MaintenanceError(.invalidSave, "\(src) is neither a <TITLEID> folder nor a saves folder")
        }
        if let explicit, let found, found.0 != explicit {
            throw MaintenanceError(.invalidSave, "title id \(explicit) was asked for, but the saves belong to \(found.0) (\(found.1.rawValue))")
        }
        guard case let (titleID, idSource)? = found ?? explicit.map({ ($0, TitleIDSource.explicit) }) else {
            throw MaintenanceError(.invalidSave, "no 8-hex title id for \(src): name its folder <TITLEID>, set game_dir, or pass one")
        }

        let stats = try validateSaves(saves, isCancelled: isCancelled)
        let titleDir = paths.dataDir.path + "/" + titleID
        let destination = titleDir + "/saves"
        if overlaps(src, titleDir) {
            throw MaintenanceError(.unsafePath, "\(src) overlaps the destination \(titleDir); use restoreSaveBackup for backups")
        }
        try checkNoLinks(destination, "save destination")
        var existing: ExistingSaves?
        if let info = FS.info(destination) {
            guard info.type == S_IFDIR else { throw MaintenanceError(.unsafePath, "\(destination) is not a folder") }
            var files = 0
            var bytes: UInt64 = 0
            try walk(destination, isCancelled) { p, type, size in
                if type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(p) is a symbolic link") }
                if type != S_IFDIR { files += 1 }
                if type == S_IFREG { bytes += size }
            }
            existing = ExistingSaves(url: URL(fileURLWithPath: destination, isDirectory: true), files: files, bytes: bytes)
        }
        return SaveImportPreview(
            paths: paths, source: URL(fileURLWithPath: saves, isDirectory: true), layout: layout,
            titleID: titleID, titleIDSource: idSource, destination: URL(fileURLWithPath: destination, isDirectory: true),
            stats: stats, existing: existing,
            plannedBackup: existing.map { _ in URL(fileURLWithPath: titleDir + "/saves.backup-" + nameSuffix(), isDirectory: true) },
            warnings: warnings)
    }

    /// Copies validated saves into place through a staging folder; existing saves are
    /// moved to a new backup, and put back if anything fails before the commit.
    public static func importSaves(
        source: URL,
        root: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        targetTitleID: String? = nil,
        overwriteConfirmed: Bool,
        isCancelled: () -> Bool = { false },
        nameSuffix: () -> String = uniqueSuffix,
        beforeCommit: () throws -> Void = {}
    ) throws -> SaveImportResult {
        let preview = try inspectSaveImport(source: source, root: root, environment: environment,
                                            targetTitleID: targetTitleID, isCancelled: isCancelled, nameSuffix: nameSuffix)
        try requireGameChecked(preview.paths)
        if let existing = preview.existing, !overwriteConfirmed {
            throw MaintenanceError(.notConfirmed, "\(existing.url.path) exists (\(existing.files) files); importing replaces it only with overwriteConfirmed: true")
        }
        let destination = preview.destination.path
        let titleDir = (destination as NSString).deletingLastPathComponent
        try FS.createDirectories(titleDir)
        try checkNoLinks(titleDir, "save destination")
        let staging = try FS.makeUniqueDirectory(prefix: titleDir + "/.saves-import-staging-") {
            nameSuffix() + "-" + UUID().uuidString.lowercased()
        }
        var backup: String?
        do {
            try copyTree(preview.source.path, staging, isCancelled)
            let copied = try validateSaves(staging, isCancelled: isCancelled)
            guard copied == preview.stats else {
                throw MaintenanceError(.invalidSave, "the staged copy differs from \(preview.source.path); it changed during the import")
            }
            try checkNoLinks(destination, "save destination")
            if let info = FS.info(destination) {
                guard info.type == S_IFDIR else { throw MaintenanceError(.unsafePath, "\(destination) is not a folder") }
                if !overwriteConfirmed {
                    throw MaintenanceError(.notConfirmed, "\(destination) appeared during the import")
                }
                backup = try FS.renameUnique(destination, prefix: titleDir + "/saves.backup-", nameSuffix)
            }
            try beforeCommit()
            // Again after the hook, right before the rename: the staging tree must still be the copy.
            try checkNoLinks(titleDir, "save destination")
            guard try validateSaves(staging, isCancelled: isCancelled) == preview.stats else {
                throw MaintenanceError(.invalidSave, "the staged copy changed before the commit")
            }
            try FS.renameExclusive(staging, destination)
        } catch {
            var note = ""
            if let backup {
                do { try FS.renameExclusive(backup, destination) } catch {
                    note = "; the previous saves are still in \(backup): \(error)"
                }
            }
            if FS.info(staging) != nil { try? FileManager.default.removeItem(atPath: staging) }
            let e = error as? MaintenanceError ?? MaintenanceError(.io, "\(error)")
            throw MaintenanceError(e.kind, e.message + (backup == nil ? "" : " (rolled back)") + note)
        }
        return SaveImportResult(
            destination: preview.destination, backup: backup.map { URL(fileURLWithPath: $0, isDirectory: true) },
            stats: preview.stats,
            restore: backup.map { "Maintenance.restoreSaveBackup(backup: \($0)), or move \(destination) away and run: mv -n \(shellQuoted($0)) \(shellQuoted(destination))" })
    }

    /// Makes a `saves.backup-*` folder the title's saves again. Current saves, if any,
    /// move to a new backup first; returns where they went.
    @discardableResult
    public static func restoreSaveBackup(
        backup: URL,
        root: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        nameSuffix: () -> String = uniqueSuffix
    ) throws -> URL? {
        let paths = try resolvePaths(root: root, environment: environment)
        try requireGameChecked(paths)
        let b = try canonical(backup.path, "save backup")
        let titleDir = (b as NSString).deletingLastPathComponent
        guard (b as NSString).lastPathComponent.hasPrefix("saves.backup-"),
              isHex((titleDir as NSString).lastPathComponent, 8),
              (titleDir as NSString).deletingLastPathComponent.lowercased() == paths.dataDir.path.lowercased() else {
            throw MaintenanceError(.unsafePath, "\(b) is not a save backup under \(paths.dataDir.path)")
        }
        try checkNoLinks(b, "save backup")
        guard FS.info(b)?.type == S_IFDIR else { throw MaintenanceError(.io, "\(b) is missing") }
        let noLinks: (String, mode_t, UInt64) throws -> Void = { p, type, _ in
            if type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(p) is a symbolic link") }
        }
        try walk(b, { false }, noLinks)
        let destination = titleDir + "/saves"
        var aside: String?
        if let info = FS.info(destination) {
            guard info.type == S_IFDIR else { throw MaintenanceError(.unsafePath, "\(destination) is not a folder") }
            try walk(destination, { false }, noLinks)
            aside = try FS.renameUnique(destination, prefix: titleDir + "/saves.backup-", nameSuffix)
        }
        do {
            try FS.renameExclusive(b, destination)
        } catch {
            if let aside { try? FS.renameExclusive(aside, destination) }
            throw error
        }
        return aside.map { URL(fileURLWithPath: $0, isDirectory: true) }
    }
}

// MARK: - Path rules

extension Maintenance {
    static var cancelled: MaintenanceError { MaintenanceError(.cancelled, "cancelled") }

    /// An absolute path with `.` and empty parts dropped; `..` is refused, never resolved.
    static func canonical(_ raw: String, _ what: String) throws -> String {
        guard raw.hasPrefix("/") else { throw MaintenanceError(.config, "\(what) is not an absolute path: \(raw)") }
        var parts: [String] = []
        for part in raw.split(separator: "/") where part != "." {
            if part == ".." { throw MaintenanceError(.unsafePath, "\(what) has a `..` component: \(raw)") }
            parts.append(String(part))
        }
        // macOS's /var, /tmp and /etc link into /private: use the real path so the link check passes them.
        if let first = parts.first, ["var", "tmp", "etc"].contains(first), FS.info("/" + first)?.type == S_IFLNK,
           let target = try? FileManager.default.destinationOfSymbolicLink(atPath: "/" + first),
           target == "private/" + first || target == "/private/" + first {
            parts.insert("private", at: 0)
        }
        return "/" + parts.joined(separator: "/")
    }

    static func isRelative(_ raw: String) -> Bool {
        !raw.hasPrefix("/") && !raw.hasPrefix("\\") && !hasDriveLetter(raw)
    }

    static func hasDriveLetter(_ raw: String) -> Bool {
        let c = Array(raw.prefix(2))
        return c.count == 2 && c[1] == ":" && c[0].isASCII && c[0].isLetter
    }

    /// A path as the runtime under Wine sees it: Z: is the Mac's /, C: the prefix's drive_c.
    static func mapWine(_ raw: String, prefix: String, _ what: String) throws -> String {
        if hasDriveLetter(raw) {
            let rest = String(raw.dropFirst(2)).replacingOccurrences(of: "\\", with: "/")
            guard rest.hasPrefix("/") else { throw MaintenanceError(.config, "\(what) \(raw) is relative to a drive") }
            switch raw.first!.lowercased() {
            case "z": return try canonical(rest, what)
            case "c": return try canonical(prefix + "/drive_c" + rest, what)
            default: throw MaintenanceError(.config, "\(what) \(raw) is on drive \(raw.first!):, which has no macOS folder")
            }
        }
        guard raw.hasPrefix("/"), !raw.contains("\\") else {
            throw MaintenanceError(.config, "\(what) \(raw) is not an absolute Wine or macOS path")
        }
        return try canonical(raw, what)
    }

    /// The user whose `AppData/Local/winmac` the runtime writes (LOCALAPPDATA under Wine).
    static func wineUser(prefix: String) throws -> String {
        let users = prefix + "/drive_c/users"
        guard FS.info(users)?.type == S_IFDIR else {
            throw MaintenanceError(.config, "the Wine prefix \(prefix) is not set up yet (no drive_c/users)")
        }
        var names: [String] = []
        for name in try FS.list(users) where name != "Public" {
            switch FS.info(users + "/" + name)?.type {
            case S_IFDIR: names.append(name)
            case S_IFLNK: throw MaintenanceError(.unsafePath, "\(users)/\(name) is a symbolic link")
            default: continue
            }
        }
        let owners = names.filter { FS.info("\(users)/\($0)/AppData/Local/winmac")?.type == S_IFDIR }
        if owners.count > 1 {
            throw MaintenanceError(.ambiguous, "several Wine users have WinMac files (\(owners.joined(separator: ", "))); set WINMAC_CACHE_DIR and WINMAC_DATA_DIR")
        }
        if let only = owners.first { return only }
        if names.contains("crossover") { return "crossover" }
        if names.count == 1 { return names[0] }
        throw MaintenanceError(.ambiguous, "cannot tell which Wine user under \(users) runs WinMac; set WINMAC_CACHE_DIR and WINMAC_DATA_DIR")
    }

    /// Refuses a link at any existing component of `path`.
    static func checkNoLinks(_ path: String, _ what: String) throws {
        var current = ""
        for part in path.split(separator: "/") {
            current += "/" + part
            guard let info = FS.info(current) else { return }
            if info.type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(what): \(current) is a symbolic link") }
        }
    }

    /// `a` is `b` or inside it. Case-insensitive, as APFS is by default.
    static func within(_ a: String, _ b: String) -> Bool {
        let a = a.lowercased(), b = b.lowercased()
        return b == "/" || a == b || a.hasPrefix(b + "/")
    }

    static func overlaps(_ a: String, _ b: String) -> Bool { within(a, b) || within(b, a) }

    static func components(_ p: String) -> [String] { p.split(separator: "/").map(String.init) }

    /// `<root>/target/wineprefix-play/drive_c/users/<user>/AppData/Local/winmac/{cache,data}`:
    /// the one place inside the repository the default prefix puts WinMac's folders.
    static func isDefaultUnderRoot(_ p: String, root: String) -> Bool {
        guard within(p, root) else { return false }
        let rel = Array(components(p).dropFirst(components(root).count))
        return rel.count == 9 && Array(rel[0..<4]) == ["target", "wineprefix-play", "drive_c", "users"]
            && !rel[4].isEmpty && Array(rel[5..<8]) == ["AppData", "Local", "winmac"]
            && (rel[8] == "cache" || rel[8] == "data")
    }

    struct GuardContext {
        let root, home, prefix: String
        let game: String?
    }

    /// Refuses a cache or data folder that holds, or sits in, something it must not touch.
    static func guardManaged(_ p: String, _ what: String, _ ctx: GuardContext) throws {
        try checkNoLinks(p, what)
        func refuse(_ why: String) -> MaintenanceError { MaintenanceError(.unsafePath, "refusing \(what) \(p): \(why)") }
        if let game = ctx.game, overlaps(p, game) { throw refuse("it overlaps the game folder \(game)") }
        let defaultPlace = isDefaultUnderRoot(p, root: ctx.root)
        if overlaps(p, ctx.root) && !defaultPlace { throw refuse("it overlaps the WinMac repository \(ctx.root)") }
        let home = ctx.home
        for kept in ["/", "/Users", home, home + "/Desktop", home + "/Documents", home + "/Downloads"] where within(kept, p) {
            throw refuse("it would hold \(kept)")
        }
        for system in ["/System", "/Library", "/Applications"] where overlaps(p, system) {
            throw refuse("it overlaps \(system)")
        }
        if within(ctx.prefix, p) { throw refuse("it would hold the Wine prefix \(ctx.prefix)") }
        if within(p, ctx.prefix) {
            // drive_c, drive_c/users, a user, its AppData or AppData/Local.
            let rel = Array(components(p).dropFirst(components(ctx.prefix).count))
            let shape = ["drive_c", "users", nil, "AppData", "Local"]
            if rel.count <= shape.count && zip(rel, shape).allSatisfy({ $1 == nil || $0.lowercased() == $1!.lowercased() }) {
                throw refuse("it is a folder of the Wine prefix itself")
            }
        }
        if !defaultPlace {
            // policy.rs: another clone of the repository is found by its marker file.
            var at = p
            while at != "/" {
                if FS.info(at + "/.winmac-root") != nil { throw refuse("\(at) is a WinMac source tree") }
                at = (at as NSString).deletingLastPathComponent
            }
        }
    }

    static func isHex(_ s: String, _ count: Int) -> Bool {
        s.utf8.count == count && s.utf8.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 70) || ($0 >= 97 && $0 <= 102) }
    }

    /// `metal-cache-v1-f<digits>`, the Metal bridge's folder per GPU family.
    static func isMetalCacheName(_ name: String) -> Bool {
        let digits = name.utf8.dropFirst("metal-cache-v1-f".utf8.count)
        return name.hasPrefix("metal-cache-v1-f") && !digits.isEmpty && digits.allSatisfy { $0 >= 48 && $0 <= 57 }
    }

    static func shellQuoted(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }

    /// Visits every entry below `dir` (not following links) before descending into it.
    static func walk(_ dir: String, _ isCancelled: () -> Bool,
                     _ visit: (String, mode_t, UInt64) throws -> Void) throws {
        for name in try FS.list(dir) {
            if isCancelled() { throw cancelled }
            let p = dir + "/" + name
            guard let info = FS.info(p) else { throw MaintenanceError(.io, "\(p) disappeared") }
            try visit(p, info.type, info.size)
            if info.type == S_IFDIR { try walk(p, isCancelled, visit) }
        }
    }

    /// Copies folders and regular files only.
    static func copyTree(_ from: String, _ to: String, _ isCancelled: () -> Bool) throws {
        for name in try FS.list(from) {
            if isCancelled() { throw cancelled }
            let (src, dst) = (from + "/" + name, to + "/" + name)
            switch FS.info(src)?.type {
            case S_IFDIR:
                guard mkdir(dst, 0o755) == 0 else { throw FS.posixError("cannot create \(dst)") }
                try copyTree(src, dst, isCancelled)
            case S_IFREG:
                do { try FileManager.default.copyItem(atPath: src, toPath: dst) } catch {
                    throw MaintenanceError(.io, "cannot copy \(src): \(error.localizedDescription)")
                }
            default:
                throw MaintenanceError(.unsafePath, "\(src) is not a folder or a regular file")
            }
        }
    }
}

// MARK: - Config file

extension Maintenance {
    static let pathKeys: Set<String> = ["game_dir", "cache_dir", "data_dir", "test_titles", "fidelityfx_dir", "title_profile"]

    /// The `[paths]` table of a WinMac config (config.rs `FileConfig`, unknown fields refused).
    /// Covers what winmac.toml uses: comments, '...' and "..." strings, string arrays.
    // shortcut: multi-line strings, dotted/quoted keys and inline tables fail closed, add them if a config needs them.
    static func parsePathsTOML(_ text: String, source: String) throws -> [String: String] {
        let s = Array(text.unicodeScalars)
        var i = 0
        func fail(_ m: String) -> MaintenanceError {
            let line = s[..<min(i, s.count)].filter { $0 == "\n" }.count + 1
            return MaintenanceError(.config, "\(source):\(line): \(m)")
        }
        func peek(_ o: Int = 0) -> Unicode.Scalar? { i + o < s.count ? s[i + o] : nil }
        func skipBlank() { while let c = peek(), c == " " || c == "\t" { i += 1 } }
        func skipComment() { if peek() == "#" { while let c = peek(), c != "\n" { i += 1 } } }
        func skipSpace() {
            while true {
                skipBlank()
                skipComment()
                guard let c = peek(), c == "\n" || c == "\r" else { return }
                i += 1
            }
        }
        func endOfLine() throws {
            skipBlank()
            skipComment()
            if peek() == "\r" { i += 1 }
            guard peek() == nil || peek() == "\n" else { throw fail("unexpected text after a value") }
            i += 1
        }
        func bare() -> String {
            var out = String.UnicodeScalarView()
            while let c = peek(), ("A"..."Z").contains(c) || ("a"..."z").contains(c)
                    || ("0"..."9").contains(c) || c == "_" || c == "-" {
                out.append(c)
                i += 1
            }
            return String(out)
        }
        func string() throws -> String {
            guard let q = peek(), q == "\"" || q == "'" else { throw fail("expected a string") }
            if peek(1) == q && peek(2) == q { throw fail("multi-line strings are not supported") }
            i += 1
            var out = String.UnicodeScalarView()
            while true {
                guard let c = peek(), c != "\n", c != "\r" else { throw fail("unterminated string") }
                i += 1
                if c == q { return String(out) }
                if q == "\"" && c == "\\" {
                    guard let e = peek() else { throw fail("unterminated string") }
                    i += 1
                    switch e {
                    case "\"", "\\": out.append(e)
                    case "b": out.append("\u{8}")
                    case "t": out.append("\t")
                    case "n": out.append("\n")
                    case "f": out.append("\u{C}")
                    case "r": out.append("\r")
                    case "u", "U":
                        let n = e == "u" ? 4 : 8
                        guard i + n <= s.count, let v = UInt32(String(String.UnicodeScalarView(s[i..<i + n])), radix: 16),
                              let scalar = Unicode.Scalar(v) else { throw fail("invalid \\\(e) escape") }
                        out.append(scalar)
                        i += n
                    default: throw fail("invalid escape \\\(e) (write Windows paths in '...')")
                    }
                } else {
                    if (c.value < 0x20 && c != "\t") || c.value == 0x7F { throw fail("control character in a string") }
                    out.append(c)
                }
            }
        }

        var inPaths = false, sawPaths = false
        var seen = Set<String>()
        var out: [String: String] = [:]
        if peek() == "\u{FEFF}" { i += 1 }
        while true {
            skipSpace()
            guard let c = peek() else { break }
            if c == "[" {
                i += 1
                if peek() == "[" { throw fail("arrays of tables are not part of the config") }
                skipBlank()
                let name = bare()
                skipBlank()
                guard peek() == "]", !name.isEmpty else { throw fail("unsupported table header") }
                i += 1
                guard name == "paths" else { throw fail("unknown table [\(name)]") }
                guard !sawPaths else { throw fail("duplicate table [paths]") }
                sawPaths = true
                inPaths = true
                try endOfLine()
                continue
            }
            let key = bare()
            guard !key.isEmpty else { throw fail("unsupported key syntax") }
            skipBlank()
            guard peek() == "=" else { throw fail("expected `=` after \(key)") }
            i += 1
            skipBlank()
            guard inPaths, pathKeys.contains(key) else { throw fail("unknown field `\(key)`") }
            guard seen.insert(key).inserted else { throw fail("duplicate key `\(key)`") }
            if key == "test_titles" {
                guard peek() == "[" else { throw fail("test_titles must be an array of strings") }
                i += 1
                skipSpace()
                while peek() != "]" {
                    _ = try string()
                    skipSpace()
                    if peek() == "," {
                        i += 1
                        skipSpace()
                    } else if peek() != "]" {
                        throw fail("expected `,` or `]` in test_titles")
                    }
                }
                i += 1
            } else {
                out[key] = try string()
            }
            try endOfLine()
        }
        return out
    }
}

// MARK: - Save format (xgamesave.rs, runtime.rs)

extension Maintenance {
    /// xgamesave.rs `file_name`: letters, digits, `-`, `_` stay; other bytes become `%XX`.
    static func saveFileName(_ name: String) -> String {
        name.utf8.map { b -> String in
            keptByte(b) ? String(UnicodeScalar(b)) : String(format: "%%%02X", UInt32(b))
        }.joined()
    }

    static func keptByte(_ b: UInt8) -> Bool {
        (48...57).contains(b) || (65...90).contains(b) || (97...122).contains(b) || b == 45 || b == 95
    }

    /// xgamesave.rs `container_dir`: readable name (100 bytes at most), `~`, FNV-1a 64 of the exact name.
    static func containerFolderName(_ name: String) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in name.utf8 { hash = (hash ^ UInt64(b)) &* 0x100_0000_01b3 }
        let hex = String(hash, radix: 16)
        return String(saveFileName(name).prefix(100)) + "~" + String(repeating: "0", count: 16 - hex.count) + hex
    }

    /// xgamesave.rs `valid_container`.
    static func validContainerName(_ name: String) -> Bool {
        let bytes = Array(name.utf8)
        let cut = bytes.lastIndex(of: UInt8(ascii: "/"))
        let path = cut.map { bytes[..<$0] } ?? []
        let file = cut.map { bytes[($0 + 1)...] } ?? bytes[...]
        func alnum(_ b: UInt8) -> Bool { (48...57).contains(b) || (65...90).contains(b) || (97...122).contains(b) }
        return bytes.count <= 256
            && path.allSatisfy { alnum($0) || $0 == 95 || $0 == 47 }
            && !file.isEmpty && file.last != 46
            && !zip(file, file.dropFirst()).contains { $0 == 46 && $1 == 46 }
            && file.allSatisfy { alnum($0) || $0 == 95 || $0 == 46 || $0 == 45 }
    }

    /// xgamesave.rs `parse_manifest`: u32-LE length-prefixed UTF-8 strings, at least two, nothing left over.
    static func parseManifest(_ d: [UInt8]) -> [String]? {
        var out: [String] = []
        var i = 0
        while i < d.count {
            guard d.count - i >= 4 else { return nil }
            let len = Int(d[i]) | Int(d[i + 1]) << 8 | Int(d[i + 2]) << 16 | Int(d[i + 3]) << 24
            i += 4
            guard d.count - i >= len, let s = String(bytes: d[i..<i + len], encoding: .utf8) else { return nil }
            out.append(s)
            i += len
        }
        return out.count >= 2 ? out : nil
    }

    /// xgamesave.rs `version_number`: `v1`, `v2`, ...; not `v0`, `v01` or `v+1`.
    static func versionNumber(_ name: String) -> UInt64? {
        guard name.hasPrefix("v"), let n = UInt64(name.dropFirst()), n > 0, "v\(n)" == name else { return nil }
        return n
    }

    /// The tree must be what xgamesave.rs loads: `<XUID>/<config>/<name~hash>/v<N>/{manifest,0..}`.
    static func validateSaves(_ saves: String, isCancelled: () -> Bool) throws -> SaveStats {
        func bad(_ m: String) -> MaintenanceError { MaintenanceError(.invalidSave, "\(saves): \(m)") }
        guard let root = FS.info(saves) else { throw bad("no such folder") }
        if root.type == S_IFLNK { throw MaintenanceError(.unsafePath, "\(saves) is a symbolic link") }
        guard root.type == S_IFDIR else { throw bad("not a folder") }
        var files = 0
        var bytes: UInt64 = 0
        try walk(saves, isCancelled) { p, type, size in
            switch type {
            case S_IFDIR: break
            case S_IFREG:
                files += 1
                bytes += size
            case S_IFLNK: throw MaintenanceError(.unsafePath, "\(p) is a symbolic link")
            default: throw MaintenanceError(.unsafePath, "\(p) is not a regular file")
            }
        }
        func entries(_ dir: String) throws -> [String] { try FS.list(dir).filter { $0 != ".DS_Store" } }
        let users = try entries(saves)
        guard !users.isEmpty else { throw bad("is empty") }
        var containers = 0
        for user in users {
            let up = saves + "/" + user
            guard FS.info(up)?.type == S_IFDIR, isHex(user, 16), user == user.uppercased() else {
                throw bad("\(user) is not a user folder (16 upper-case hex digits)")
            }
            for config in try entries(up) {
                let cp = up + "/" + config
                guard FS.info(cp)?.type == S_IFDIR, isEncodedName(config) else {
                    throw bad("\(user)/\(config) is not a configuration folder")
                }
                for container in try entries(cp) {
                    let kp = cp + "/" + container
                    guard FS.info(kp)?.type == S_IFDIR, container.contains("~") else {
                        throw bad("\(user)/\(config)/\(container) is not a container folder (old or unfinished layouts are not imported)")
                    }
                    let versions = try entries(kp)
                    guard !versions.isEmpty else { throw bad("\(container) has no committed version") }
                    for version in versions {
                        let vp = kp + "/" + version
                        guard FS.info(vp)?.type == S_IFDIR, versionNumber(version) != nil else {
                            throw bad("\(container)/\(version) is not a committed version (v1, v2, ...)")
                        }
                        let name = try loadVersion(vp, bad)
                        guard containerFolderName(name) == container else {
                            throw bad("\(container) does not hold container \(name)")
                        }
                    }
                    containers += 1
                }
            }
        }
        guard containers > 0 else { throw bad("holds no committed container") }
        return SaveStats(containers: containers, files: files, bytes: bytes)
    }

    /// A `file_name` result: allowed bytes and `%XX` escapes, never a dot.
    static func isEncodedName(_ s: String) -> Bool {
        let b = Array(s.utf8)
        var i = 0
        while i < b.count {
            if b[i] == 37 {
                guard i + 2 < b.count, isHex(String(decoding: b[i + 1...i + 2], as: UTF8.self), 2) else { return false }
                i += 3
            } else {
                guard keptByte(b[i]) else { return false }
                i += 1
            }
        }
        return !b.isEmpty
    }

    /// xgamesave.rs `load`: the manifest parses, its name is valid, blob `i` is the regular file `i`.
    static func loadVersion(_ dir: String, _ bad: (String) -> MaintenanceError) throws -> String {
        let manifest = dir + "/manifest"
        guard FS.info(manifest)?.type == S_IFREG, let data = FileManager.default.contents(atPath: manifest),
              let names = parseManifest([UInt8](data)) else {
            throw bad("\(manifest) is missing or corrupt")
        }
        guard validContainerName(names[0]) else { throw bad("\(manifest) names an invalid container \(names[0])") }
        let blobs = names.count - 2
        for i in 0..<blobs where FS.info("\(dir)/\(i)")?.type != S_IFREG {
            throw bad("\(dir) is missing blob \(i)")
        }
        for entry in try FS.list(dir) where entry != "manifest" && entry != ".DS_Store" {
            guard let n = Int(entry), n >= 0, n < blobs, String(n) == entry else { throw bad("\(dir)/\(entry) is not part of the version") }
        }
        return names[0]
    }

    /// `Game/TitleId` of `<game>/MicrosoftGame.config` as runtime.rs reads it, if it is 8 hex digits.
    static func titleIDFromGame(_ game: String) throws -> String? {
        let path = game + "/MicrosoftGame.config"
        try checkNoLinks(path, "MicrosoftGame.config")
        guard FS.info(path)?.type == S_IFREG, let data = FileManager.default.contents(atPath: path) else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        guard let id = xmlElements(text).first(where: { $0.0 == "Game/TitleId" })?.1, isHex(id, 8) else { return nil }
        return id.uppercased()
    }

    /// runtime.rs `elements`: each element's path and text; comments, CDATA and declarations skipped.
    static func xmlElements(_ text: String) -> [(String, String)] {
        var out: [(String, String)] = []
        var path: [String] = []
        var rest = Substring(text)
        while let open = rest.firstIndex(of: "<") {
            rest = rest[open...]
            let end: String.Index?
            if rest.hasPrefix("<!--") {
                end = rest.range(of: "-->")?.upperBound
            } else if rest.hasPrefix("<![CDATA[") {
                end = rest.range(of: "]]>")?.upperBound
            } else {
                end = xmlTagEnd(rest)
            }
            guard let end else { break }
            let tag = rest[rest.index(after: rest.startIndex)..<rest.index(before: end)]
            rest = rest[end...]
            if tag.hasPrefix("!") || tag.hasPrefix("?") { continue }
            if tag.hasPrefix("/") {
                if let at = path.lastIndex(of: tag.dropFirst().trimmingCharacters(in: .whitespacesAndNewlines)) {
                    path.removeSubrange(at...)
                }
                continue
            }
            var open = tag
            while open.hasSuffix("/") { open = open.dropLast() }
            path.append(open.split(whereSeparator: { $0.isWhitespace }).first.map(String.init) ?? "")
            var body = xmlFieldText(rest)
            for (entity, c) in [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&apos;", "'"), ("&amp;", "&")] {
                body = body.replacingOccurrences(of: entity, with: c)
            }
            out.append((path.joined(separator: "/"), body))
            if tag.hasSuffix("/") { path.removeLast() }
        }
        return out
    }

    /// runtime.rs `field_text`: text up to the first child, comments inside skipped.
    static func xmlFieldText(_ text: Substring) -> String {
        var out = ""
        var rest = text
        while true {
            guard let open = rest.firstIndex(of: "<") else {
                out += rest
                break
            }
            out += rest[..<open]
            guard rest[open...].hasPrefix("<!--"), let end = rest[open...].range(of: "-->") else { break }
            rest = rest[end.upperBound...]
        }
        return out.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// runtime.rs `tag_end`: a `>` inside a quoted attribute does not end the tag.
    static func xmlTagEnd(_ text: Substring) -> String.Index? {
        var quote: Character?
        var at = text.startIndex
        while at < text.endIndex {
            let c = text[at]
            if let q = quote {
                if c == q { quote = nil }
            } else if c == "\"" || c == "'" {
                quote = c
            } else if c == ">" {
                return text.index(after: at)
            }
            at = text.index(after: at)
        }
        return nil
    }
}

// MARK: - File system

enum FS {
    /// `lstat`: the type bits and size, without following a link.
    static func info(_ p: String) -> (type: mode_t, size: UInt64)? {
        var st = stat()
        guard lstat(p, &st) == 0 else { return nil }
        return (st.st_mode & S_IFMT, UInt64(max(st.st_size, 0)))
    }

    static func list(_ dir: String) throws -> [String] {
        do { return try FileManager.default.contentsOfDirectory(atPath: dir).sorted() } catch {
            throw MaintenanceError(.io, "cannot list \(dir): \(error.localizedDescription)")
        }
    }

    static func posixError(_ what: String) -> MaintenanceError {
        MaintenanceError(.io, "\(what): \(String(cString: strerror(errno)))")
    }

    static func createDirectories(_ p: String) throws {
        do { try FileManager.default.createDirectory(atPath: p, withIntermediateDirectories: true) } catch {
            throw MaintenanceError(.io, "cannot create \(p): \(error.localizedDescription)")
        }
    }

    /// Moves without replacing anything (FileManager refuses an existing destination).
    static func move(_ from: String, _ to: String) throws {
        do { try FileManager.default.moveItem(atPath: from, toPath: to) } catch {
            throw MaintenanceError(.io, "cannot move \(from) to \(to): \(error.localizedDescription)")
        }
    }

    /// One atomic rename that fails if `to` exists (rename(2) alone replaces an empty folder).
    static func renameExclusive(_ from: String, _ to: String) throws {
        guard renamex_np(from, to, UInt32(RENAME_EXCL)) == 0 else { throw posixError("cannot move \(from) to \(to)") }
    }

    /// Renames `from` to `prefix + suffix()`, trying new suffixes while the name is taken.
    static func renameUnique(_ from: String, prefix: String, _ suffix: () -> String) throws -> String {
        for _ in 0..<32 {
            let to = prefix + suffix()
            if renamex_np(from, to, UInt32(RENAME_EXCL)) == 0 { return to }
            guard errno == EEXIST || errno == ENOTEMPTY else { throw posixError("cannot move \(from) to \(to)") }
        }
        throw MaintenanceError(.io, "no free backup name for \(from)")
    }

    static func makeUniqueDirectory(prefix: String, _ suffix: () -> String) throws -> String {
        for _ in 0..<32 {
            let p = prefix + suffix()
            if mkdir(p, 0o755) == 0 { return p }
            guard errno == EEXIST else { throw posixError("cannot create \(p)") }
        }
        throw MaintenanceError(.io, "no free folder name for \(prefix)")
    }
}
