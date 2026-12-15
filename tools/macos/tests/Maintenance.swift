// swiftc tools/macos/{launcher,tests}/Maintenance.swift -o target/test-maintenance && target/test-maintenance
// Every test builds its own folders under the temporary directory: no real cache, save, Trash or defaults.
import Foundation

func check(_ ok: Bool, _ what: String, line: UInt = #line) {
    if !ok {
        print("FAIL line \(line): \(what)")
        exit(1)
    }
}

func expectError(_ kind: MaintenanceError.Kind, _ what: String, line: UInt = #line, _ body: () throws -> Void) {
    do {
        try body()
        print("FAIL line \(line): \(what): no error")
        exit(1)
    } catch let e as MaintenanceError {
        if e.kind != kind {
            print("FAIL line \(line): \(what): expected \(kind), got \(e)")
            exit(1)
        }
    } catch {
        print("FAIL line \(line): \(what): \(error)")
        exit(1)
    }
}

final class Fixture {
    let fm = FileManager.default
    /// As FileManager names it (/var/folders/...).
    let raw: String
    /// The same folder without links (/private/var/folders/...).
    let base: String
    var root: String { base + "/repo" }
    var home: String { base + "/home" }
    var prefix: String { root + "/target/wineprefix-play" }
    var users: String { prefix + "/drive_c/users" }
    var local: String { users + "/crossover/AppData/Local/winmac" }
    var cache: String { local + "/cache" }
    var data: String { local + "/data" }
    /// The repository through /var, so resolution must handle macOS's own links.
    var rootURL: URL { URL(fileURLWithPath: raw + "/repo") }

    init() throws {
        raw = fm.temporaryDirectory.appendingPathComponent("winmac-maintenance-" + UUID().uuidString).path
        try fm.createDirectory(atPath: raw, withIntermediateDirectories: true)
        let real = realpath(raw, nil)!
        base = String(cString: real)
        free(real)
        try write(root + "/.winmac-root", "")
        try dir(home + "/Documents")
        try dir(users + "/Public")
        try dir(cache)
        try dir(data)
    }

    deinit { try? fm.removeItem(atPath: raw) }

    func env(_ extra: [String: String] = [:]) -> [String: String] {
        ["HOME": home].merging(extra) { $1 }
    }

    func dir(_ p: String) throws { try fm.createDirectory(atPath: p, withIntermediateDirectories: true) }

    func write(_ p: String, _ text: String) throws { try write(p, Data(text.utf8)) }

    func write(_ p: String, _ data: Data) throws {
        try dir((p as NSString).deletingLastPathComponent)
        try data.write(to: URL(fileURLWithPath: p))
    }

    func read(_ p: String) -> String? { fm.contents(atPath: p).map { String(decoding: $0, as: UTF8.self) } }
    func exists(_ p: String) -> Bool { var st = stat(); return lstat(p, &st) == 0 }
    func list(_ p: String) -> [String] { ((try? fm.contentsOfDirectory(atPath: p)) ?? []).sorted() }
    func link(_ p: String, to target: String) throws { try fm.createSymbolicLink(atPath: p, withDestinationPath: target) }
}

let xuid = "0009000000000001"
let container = "slot/profile.sav"

func manifest(_ strings: [String]) -> Data {
    var d = Data()
    for s in strings {
        let n = UInt32(s.utf8.count)
        d.append(contentsOf: [UInt8(n & 0xFF), UInt8(n >> 8 & 0xFF), UInt8(n >> 16 & 0xFF), UInt8(n >> 24)])
        d.append(contentsOf: Array(s.utf8))
    }
    return d
}

/// A valid one-container save tree; returns the version folder.
@discardableResult
func makeSaves(_ fx: Fixture, _ saves: String, blobs: [String: String] = ["data": "hello", "meta": "m"],
               version: String = "v1") throws -> String {
    let v = saves + "/\(xuid)/default/" + Maintenance.containerFolderName(container) + "/" + version
    let names = blobs.keys.sorted()
    try fx.write(v + "/manifest", manifest([container, "Display"] + names))
    for (i, name) in names.enumerated() { try fx.write(v + "/\(i)", blobs[name]!) }
    return v
}

func firstBlob(_ fx: Fixture, _ saves: String) -> String? {
    fx.read(saves + "/\(xuid)/default/" + Maintenance.containerFolderName(container) + "/v1/0")
}

struct HookFailure: Error {}

@main
struct MaintenanceTests {
    static func main() throws {
        var count = 0
        func test(_ name: String, _ body: () throws -> Void) rethrows {
            try body()
            count += 1
            print("ok   \(name)")
        }

        // MARK: Path resolution

        try test("default Wine prefix, user crossover, /var root") {
            let fx = try Fixture()
            try fx.dir(fx.users + "/alice/Desktop")
            let p = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env())
            check(p.root.path == fx.root, "root is the real path: \(p.root.path)")
            check(p.wineprefix.path == fx.prefix, "prefix \(p.wineprefix.path)")
            check(p.wineUser == "crossover", "user \(String(describing: p.wineUser))")
            check(p.cacheDir.path == fx.cache && p.cacheSource == .wineDefault, "cache \(p.cacheDir.path)")
            check(p.dataDir.path == fx.data && p.dataSource == .wineDefault, "data \(p.dataDir.path)")
            check(p.configFile == nil && p.metalCacheDir == nil && p.gameDir == nil, "nothing else")
        }

        try test("the one user with WinMac files wins; absolute WINEPREFIX") {
            let fx = try Fixture()
            let prefix = fx.base + "/prefix2"
            try fx.dir(prefix + "/drive_c/users/crossover/Desktop")
            try fx.dir(prefix + "/drive_c/users/bob/AppData/Local/winmac")
            let p = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env(["WINEPREFIX": prefix]))
            check(p.wineUser == "bob", "user \(String(describing: p.wineUser))")
            check(p.cacheDir.path == prefix + "/drive_c/users/bob/AppData/Local/winmac/cache", p.cacheDir.path)
        }

        try test("winmac.toml: quotes, escapes, comments, test_titles, D:\\ game_dir ignored") {
            let fx = try Fixture()
            let zCache = "Z:" + (fx.base + "/cfg-cache").replacingOccurrences(of: "/", with: "\\\\")
            try fx.write(fx.root + "/winmac.toml", """
            \u{FEFF}# WinMac config
            [paths]   # the only table
            game_dir = 'D:\\winmac-data\\game'
            cache_dir = "\(zCache)" # escaped backslashes
            data_dir = '\(fx.base)/cfg-data'
            # data_dir = 'D:\\nope'
            test_titles = [
              'D:\\titles\\a', # one
              "b",
            ]

            """)
            let p = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env())
            check(p.configFile?.path == fx.root + "/winmac.toml", "config \(String(describing: p.configFile))")
            check(p.cacheDir.path == fx.base + "/cfg-cache" && p.cacheSource == .configFile, p.cacheDir.path)
            check(p.dataDir.path == fx.base + "/cfg-data" && p.dataSource == .configFile, p.dataDir.path)
            check(p.gameDir == nil && p.warnings.contains { $0.contains("game_dir") }, "\(p.warnings)")
            check(p.wineUser == nil, "no Wine user needed")
        }

        try test("environment over the file; Z:, z:/, C: and the Metal cache rules") {
            let fx = try Fixture()
            let prefix = fx.base + "/prefix2"
            try fx.dir(prefix + "/drive_c/users/bob")
            try fx.write(fx.root + "/winmac.toml", "[paths]\ncache_dir = '\(fx.base)/file-cache'\ndata_dir = '\(fx.base)/file-data'\n")
            let zCache = "Z:" + (fx.base + "/env-cache").replacingOccurrences(of: "/", with: "\\")
            var env = fx.env(["WINEPREFIX": prefix, "WINMAC_CACHE_DIR": zCache,
                              "WINMAC_DATA_DIR": "C:\\users\\bob\\winmac-data"])
            var p = try Maintenance.resolvePaths(root: fx.rootURL, environment: env)
            check(p.cacheDir.path == fx.base + "/env-cache" && p.cacheSource == .environment, p.cacheDir.path)
            check(p.dataDir.path == prefix + "/drive_c/users/bob/winmac-data" && p.dataSource == .environment, p.dataDir.path)
            check(p.metalCacheDir == nil, "Metal cache from WINMAC_CACHE_DIR is the cache itself")

            env["WINMAC_METAL_CACHE"] = fx.base + "/metal"
            p = try Maintenance.resolvePaths(root: fx.rootURL, environment: env)
            check(p.metalCacheDir?.path == fx.base + "/metal", "\(String(describing: p.metalCacheDir))")

            env["WINMAC_METAL_CACHE"] = "1"
            p = try Maintenance.resolvePaths(root: fx.rootURL, environment: env)
            check(p.metalCacheDir == nil && p.warnings.contains { $0.contains("WINMAC_METAL_CACHE") }, "1 is not a path")

            env["WINMAC_METAL_CACHE"] = ""
            env["WINMAC_CACHE_DIR"] = "z:" + fx.base + "/lower-z"
            p = try Maintenance.resolvePaths(root: fx.rootURL, environment: env)
            check(p.cacheDir.path == fx.base + "/lower-z" && p.metalCacheDir == nil, p.cacheDir.path)

            env["WINMAC_CACHE_DIR"] = "C:\\winmac-cache"
            p = try Maintenance.resolvePaths(root: fx.rootURL, environment: env)
            check(p.cacheDir.path == prefix + "/drive_c/winmac-cache", p.cacheDir.path)
            check(p.metalCacheDir == nil, "the Metal bridge does not map C:")

            env["WINMAC_CONFIG"] = "other.toml"
            try fx.write(fx.root + "/other.toml", "[paths]\ndata_dir = 'Z:\\\(fx.base.dropFirst())/other-data'\n")
            env["WINMAC_DATA_DIR"] = nil
            p = try Maintenance.resolvePaths(root: fx.rootURL, environment: env)
            check(p.configFile?.path == fx.root + "/other.toml", "relative WINMAC_CONFIG is read from the root")
            check(p.dataDir.path == fx.base + "/other-data", p.dataDir.path)
        }

        try test("fail closed: missing WINMAC_CONFIG, ambiguous or missing users, unmapped drives") {
            let fx = try Fixture()
            try fx.write(fx.root + "/winmac.toml", "[paths]\n")
            expectError(.config, "missing WINMAC_CONFIG never falls back to winmac.toml") {
                _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env(["WINMAC_CONFIG": fx.base + "/missing.toml"]))
            }
            try fx.dir(fx.users + "/alice/AppData/Local/winmac")
            expectError(.ambiguous, "two users with WinMac files") {
                _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env())
            }
            try fx.dir(fx.base + "/empty-prefix")
            expectError(.config, "prefix without drive_c/users") {
                _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env(["WINEPREFIX": fx.base + "/empty-prefix"]))
            }
            let set = ["WINMAC_CACHE_DIR": fx.base + "/c", "WINMAC_DATA_DIR": fx.base + "/d"]
            for bad in ["D:\\winmac\\cache", "cache", "Z:cache", "\\\\server\\share"] {
                expectError(.config, "cache \(bad)") {
                    _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env(set.merging(["WINMAC_CACHE_DIR": bad]) { $1 }))
                }
            }
            try fx.write(fx.root + "/winmac.toml", "[paths]\ndata_dir = 'D:\\winmac-data\\data'\n")
            expectError(.config, "data_dir on D:") {
                _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env(["WINMAC_CACHE_DIR": fx.base + "/c"]))
            }
        }

        try test("malformed TOML fails closed") {
            let fx = try Fixture()
            let cases = [
                "[paths]\nfoo = 'x'\n",
                "[paths]\ncache_dir = \"D:\\winmac\"\n",
                "[paths]\ncache_dir = 'unterminated\n",
                "[other]\n",
                "[paths]\ncache_dir = '/a'\ncache_dir = '/b'\n",
                "cache_dir = '/a'\n[paths]\n",
                "[paths]\ncache_dir = '/a' trailing\n",
                "[paths]\ncache_dir = 3\n",
                "[paths]\ntest_titles = ['a' 'b']\n",
                "[paths]\n[paths]\n",
                "[paths]\ncache_dir = '''/a'''\n",
            ]
            for text in cases {
                try fx.write(fx.root + "/winmac.toml", text)
                expectError(.config, "TOML \(text.debugDescription)") {
                    _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env())
                }
            }
        }

        try test("traversal and dangerous overrides are refused") {
            let fx = try Fixture()
            try fx.dir(fx.base + "/game")
            try fx.write(fx.base + "/clone/.winmac-root", "")
            let data = fx.base + "/d"
            func refuse(_ cache: String, _ extra: [String: String] = [:], line: UInt = #line) {
                expectError(.unsafePath, "cache \(cache)", line: line) {
                    _ = try Maintenance.resolvePaths(
                        root: fx.rootURL,
                        environment: fx.env(["WINMAC_CACHE_DIR": cache, "WINMAC_DATA_DIR": data].merging(extra) { $1 }))
                }
            }
            refuse(fx.base + "/a/../cache")
            refuse("Z:\\a\\..\\cache")
            refuse(fx.home)
            refuse(fx.home + "/Documents")
            refuse(fx.base)
            refuse(fx.root)
            refuse(fx.root + "/cache")
            refuse(fx.base + "/game/cache", ["WINMAC_GAME_DIR": fx.base + "/game"])
            refuse(fx.base, ["WINMAC_GAME_DIR": fx.base + "/game"])
            refuse(data)
            refuse(data + "/cache")
            refuse("/")
            refuse("/Users")
            refuse("/Library/Caches/winmac")
            refuse(fx.prefix)
            refuse(fx.prefix + "/drive_c")
            refuse(fx.users + "/crossover/AppData/Local")
            refuse(fx.base + "/clone/cache")
            refuse(fx.base + "/c", ["WINMAC_DATA_DIR": fx.base + "/x/../d"])
            refuse(fx.base + "/c", ["WINMAC_DATA_DIR": fx.home])
            try fx.dir(fx.base + "/real-cache")
            try fx.link(fx.base + "/link-cache", to: fx.base + "/real-cache")
            refuse(fx.base + "/link-cache")
            refuse(fx.base + "/link-cache/sub")
            refuse(fx.base + "/c", ["WINMAC_DATA_DIR": fx.base + "/link-cache/data"])
        }

        // MARK: Cache

        try test("cache preview, clear to a backup, restore") {
            let fx = try Fixture()
            let metal = fx.base + "/metal"
            try fx.write(fx.cache + "/shaders/a.bin", "abc")
            try fx.write(fx.cache + "/pipelines/p.bin", "12345")
            try fx.write(fx.cache + "/images/x/y.img", "1234567")
            try fx.write(fx.cache + "/metal-cache-v1-f1009/ir/z", "12345678901")
            try fx.write(fx.cache + "/crash-1a.bin", "crash")
            try fx.write(fx.cache + "/notes/keep.txt", "keep")
            try fx.dir(fx.cache + "/metal-cache-v1-fX")
            try fx.write(fx.data + "/639AA8DD/settings.ini", "settings")
            try fx.write(metal + "/metal-cache-v1-f1010/pipelines.metallib", "1234")
            try fx.write(metal + "/shaders/s", "s")
            let env = fx.env(["WINMAC_METAL_CACHE": metal])

            let preview = try Maintenance.inspectCache(root: fx.rootURL, environment: env)
            let names = preview.targets.map { $0.url.path.replacingOccurrences(of: fx.base + "/", with: "") }
            let local = fx.cache.replacingOccurrences(of: fx.base + "/", with: "")
            check(names == ["images", "metal-cache-v1-f1009", "pipelines", "shaders"].map { local + "/" + $0 }
                  + ["metal/metal-cache-v1-f1010"], "\(names)")
            check(preview.totalBytes == 30, "bytes \(preview.totalBytes)")
            check(preview.targets.map(\.files).reduce(0, +) == 5, "files")
            check(preview.targets.first { $0.name == "metal-cache-v1-f1009" }?.kind == .metal, "kind")
            let ignored = Set(preview.ignored.map(\.path))
            check(ignored == [fx.cache + "/crash-1a.bin", fx.cache + "/notes", fx.cache + "/metal-cache-v1-fX", metal + "/shaders"],
                  "\(ignored)")
            expectError(.cancelled, "cancelled preview") {
                _ = try Maintenance.inspectCache(root: fx.rootURL, environment: env, isCancelled: { true })
            }

            let backups = fx.base + "/backups"
            expectError(.notConfirmed, "unconfirmed clear") {
                _ = try Maintenance.clearCache(root: fx.rootURL, environment: env, confirmed: false, mode: .backup(directory: URL(fileURLWithPath: backups)))
            }
            check(fx.exists(fx.cache + "/shaders/a.bin") && !fx.exists(backups), "nothing moved without confirmation")
            expectError(.unsafePath, "backup inside the cache") {
                _ = try Maintenance.clearCache(root: fx.rootURL, environment: env, confirmed: true, mode: .backup(directory: URL(fileURLWithPath: fx.cache + "/bk")))
            }
            check(!fx.exists(fx.cache + "/bk"), "no backup folder made in the cache")

            let result = try Maintenance.clearCache(root: fx.rootURL, environment: env, confirmed: true,
                                                    mode: .backup(directory: URL(fileURLWithPath: backups)))
            check(result.moved.count == 5, "moved \(result.moved.count)")
            check(result.backupDirectory?.lastPathComponent.hasPrefix("winmac-cache-") == true, "\(String(describing: result.backupDirectory))")
            for item in result.moved {
                check(!fx.exists(item.source.path) && fx.exists(item.destination.path), "moved \(item.source.path)")
                check(item.destination.path.hasPrefix(backups + "/") && item.restore.hasPrefix("mv -n "), item.restore)
            }
            check(fx.read(fx.cache + "/crash-1a.bin") == "crash" && fx.read(fx.cache + "/notes/keep.txt") == "keep"
                  && fx.exists(fx.cache + "/metal-cache-v1-fX"), "unknown entries stay")
            check(fx.read(fx.data + "/639AA8DD/settings.ini") == "settings", "data_dir untouched")
            check(fx.read(metal + "/shaders/s") == "s", "non-Metal folder in the Metal root stays")
            check(try Maintenance.inspectCache(root: fx.rootURL, environment: env).targets.isEmpty, "nothing left to clear")

            try Maintenance.restoreCacheBackup(result.moved)
            check(fx.read(fx.cache + "/shaders/a.bin") == "abc" && fx.read(fx.cache + "/images/x/y.img") == "1234567"
                  && fx.read(metal + "/metal-cache-v1-f1010/pipelines.metallib") == "1234", "restored")
            expectError(.unsafePath, "restore over a folder that is back") { try Maintenance.restoreCacheBackup(result.moved) }
        }

        try test("cache links are refused and nothing moves") {
            let fx = try Fixture()
            try fx.write(fx.base + "/outside/precious", "precious")
            try fx.link(fx.cache + "/shaders", to: fx.base + "/outside")
            let backup = CacheRemovalMode.backup(directory: URL(fileURLWithPath: fx.base + "/backups"))
            expectError(.unsafePath, "linked cache subfolder") {
                _ = try Maintenance.inspectCache(root: fx.rootURL, environment: fx.env())
            }
            expectError(.unsafePath, "linked cache subfolder, clear") {
                _ = try Maintenance.clearCache(root: fx.rootURL, environment: fx.env(), confirmed: true, mode: backup)
            }
            check(fx.read(fx.base + "/outside/precious") == "precious" && fx.exists(fx.cache + "/shaders"), "untouched")
            try fx.fm.removeItem(atPath: fx.cache + "/shaders")
            try fx.dir(fx.cache + "/pipelines")
            try fx.link(fx.cache + "/pipelines/evil", to: fx.base + "/outside/precious")
            expectError(.unsafePath, "link inside a cache subfolder") {
                _ = try Maintenance.clearCache(root: fx.rootURL, environment: fx.env(), confirmed: true, mode: backup)
            }
            check(fx.exists(fx.cache + "/pipelines/evil") && !fx.exists(fx.base + "/backups"), "untouched")
        }

        try test("regression: an unmapped game_dir blocks every write but not the preview") {
            let fx = try Fixture()
            try fx.write(fx.cache + "/shaders/probe", "probe")
            let titleDir = fx.data + "/639AA8DD"
            try makeSaves(fx, titleDir + "/saves", blobs: ["data": "OLD"])
            let src = fx.base + "/new/639AA8DD"
            try makeSaves(fx, src + "/saves", blobs: ["data": "NEW"])
            let backup = CacheRemovalMode.backup(directory: URL(fileURLWithPath: fx.base + "/backups"))
            try fx.write(fx.root + "/winmac.toml", "[paths]\ngame_dir = 'D:\\winmac-data\\game'\n")
            for env in [fx.env(["WINMAC_GAME_DIR": "D:/game"]), fx.env()] {
                let preview = try Maintenance.inspectCache(root: fx.rootURL, environment: env)
                check(preview.targets.map(\.name) == ["shaders"], "preview still works")
                expectError(.unsafePath, "clear with an unmapped game_dir") {
                    _ = try Maintenance.clearCache(root: fx.rootURL, environment: env, confirmed: true, mode: backup)
                }
                expectError(.unsafePath, "import with an unmapped game_dir") {
                    _ = try Maintenance.importSaves(source: URL(fileURLWithPath: src), root: fx.rootURL, environment: env,
                                                    overwriteConfirmed: true)
                }
                expectError(.unsafePath, "save restore with an unmapped game_dir") {
                    _ = try Maintenance.restoreSaveBackup(backup: URL(fileURLWithPath: titleDir + "/saves.backup-x"),
                                                          root: fx.rootURL, environment: env)
                }
            }
            check(fx.read(fx.cache + "/shaders/probe") == "probe" && !fx.exists(fx.base + "/backups"), "cache untouched")
            check(firstBlob(fx, titleDir + "/saves") == "OLD" && fx.list(titleDir) == ["saves"], "saves untouched")
        }

        try test("regression: a dot-named second Wine user with WinMac files is ambiguous") {
            let fx = try Fixture()
            try fx.dir(fx.users + "/.second/AppData/Local/winmac")
            expectError(.ambiguous, "crossover and .second") {
                _ = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env())
            }
            try fx.fm.removeItem(atPath: fx.local)
            let p = try Maintenance.resolvePaths(root: fx.rootURL, environment: fx.env())
            check(p.wineUser == ".second", "the only owner wins: \(String(describing: p.wineUser))")
        }

        try test("race: a link planted after the preview stops the clear") {
            let fx = try Fixture()
            try fx.write(fx.cache + "/shaders/a", "a")
            try fx.write(fx.base + "/outside/precious", "precious")
            let backups = fx.base + "/backups"
            var planted = false
            expectError(.unsafePath, "link planted between preview and move") {
                _ = try Maintenance.clearCache(root: fx.rootURL, environment: fx.env(), confirmed: true,
                                               mode: .backup(directory: URL(fileURLWithPath: backups)),
                                               isCancelled: {
                    // The backup run folder exists only once the preview is done.
                    if !planted && !fx.list(backups).isEmpty {
                        planted = true
                        try? fx.link(fx.cache + "/shaders/evil", to: fx.base + "/outside")
                    }
                    return false
                })
            }
            check(planted && fx.exists(fx.cache + "/shaders/evil") && fx.read(fx.cache + "/shaders/a") == "a", "nothing moved")
        }

        // MARK: Save import

        try test("import a <TITLEID>/saves backup") {
            let fx = try Fixture()
            let src = fx.base + "/backup/639aa8dd"
            try makeSaves(fx, src + "/saves")
            try fx.write(src + "/settings.ini", "x")
            let preview = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: src), root: fx.rootURL, environment: fx.env())
            let dest = fx.data + "/639AA8DD/saves"
            check(preview.titleID == "639AA8DD" && preview.layout == .titleFolder && preview.titleIDSource == .folderName, preview.titleID)
            check(preview.source.path == src + "/saves" && preview.destination.path == dest, preview.destination.path)
            let bytes = UInt64(manifest([container, "Display", "data", "meta"]).count + 6)
            check(preview.stats == SaveStats(containers: 1, files: 3, bytes: bytes), "\(preview.stats)")
            check(preview.existing == nil && preview.plannedBackup == nil, "nothing to replace")
            check(preview.warnings.contains { $0.contains("settings.ini") }, "\(preview.warnings)")
            let result = try Maintenance.importSaves(source: URL(fileURLWithPath: src), root: fx.rootURL,
                                                     environment: fx.env(), overwriteConfirmed: false)
            check(result.destination.path == dest && result.backup == nil && result.stats == preview.stats, "result")
            check(firstBlob(fx, dest) == "hello", "copied")
            check(fx.list(fx.data + "/639AA8DD") == ["saves"], "no staging left: \(fx.list(fx.data + "/639AA8DD"))")
            check(fx.exists(src + "/saves"), "source kept")
        }

        try test("import a saves folder: 8-hex parent, MicrosoftGame.config, explicit id") {
            let fx = try Fixture()
            let viaParent = fx.base + "/export/1A2B3C4D/saves"
            try makeSaves(fx, viaParent)
            var preview = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: viaParent), root: fx.rootURL, environment: fx.env())
            check(preview.titleID == "1A2B3C4D" && preview.layout == .savesFolder && preview.titleIDSource == .parentFolder, preview.titleID)
            _ = try Maintenance.importSaves(source: URL(fileURLWithPath: viaParent), root: fx.rootURL, environment: fx.env(), overwriteConfirmed: false)
            check(firstBlob(fx, fx.data + "/1A2B3C4D/saves") == "hello", "imported by parent id")

            let loose = fx.base + "/loose/saves"
            try makeSaves(fx, loose)
            try fx.write(fx.base + "/game/MicrosoftGame.config", """
            \u{FEFF}<?xml version="1.0" encoding="utf-8"?>
            <Game configVersion="1">
              <!-- <TitleId>00000000</TitleId> -->
              <Identity Name="x" Publisher="a > b"/>
              <![CDATA[ <TitleId>11111111</TitleId> ]]>
              <TitleId><!-- generated -->5f3e2d1c</TitleId>
            </Game>
            """)
            let gameEnv = fx.env(["WINMAC_GAME_DIR": fx.base + "/game"])
            preview = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: loose), root: fx.rootURL, environment: gameEnv)
            check(preview.titleID == "5F3E2D1C" && preview.titleIDSource == .gameConfig, preview.titleID)
            expectError(.invalidSave, "explicit id disagreeing with the game") {
                _ = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: loose), root: fx.rootURL, environment: gameEnv, targetTitleID: "ABCDEF01")
            }
            _ = try Maintenance.importSaves(source: URL(fileURLWithPath: loose), root: fx.rootURL, environment: gameEnv, overwriteConfirmed: false)
            check(firstBlob(fx, fx.data + "/5F3E2D1C/saves") == "hello", "imported by game id")

            preview = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: loose), root: fx.rootURL, environment: fx.env(), targetTitleID: "abcdef01")
            check(preview.titleID == "ABCDEF01" && preview.titleIDSource == .explicit, preview.titleID)
            expectError(.invalidSave, "no title id anywhere") {
                _ = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: loose), root: fx.rootURL, environment: fx.env())
            }
            expectError(.invalidSave, "explicit id not 8 hex") {
                _ = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: loose), root: fx.rootURL, environment: fx.env(), targetTitleID: "XYZ")
            }
        }

        try test("overwrite needs confirmation, backs up, restores") {
            let fx = try Fixture()
            let titleDir = fx.data + "/639AA8DD"
            let dest = titleDir + "/saves"
            try makeSaves(fx, dest, blobs: ["data": "OLD"])
            let src = fx.base + "/new/639AA8DD"
            try makeSaves(fx, src + "/saves", blobs: ["data": "NEW"])
            let source = URL(fileURLWithPath: src)

            let preview = try Maintenance.inspectSaveImport(source: source, root: fx.rootURL, environment: fx.env())
            check(preview.existing?.files == 2, "\(String(describing: preview.existing))")
            check(preview.plannedBackup?.lastPathComponent.hasPrefix("saves.backup-") == true, "planned backup")
            expectError(.notConfirmed, "overwrite without confirmation") {
                _ = try Maintenance.importSaves(source: source, root: fx.rootURL, environment: fx.env(), overwriteConfirmed: false)
            }
            check(firstBlob(fx, dest) == "OLD" && fx.list(titleDir) == ["saves"], "old saves untouched, nothing made")

            let result = try Maintenance.importSaves(source: source, root: fx.rootURL, environment: fx.env(), overwriteConfirmed: true)
            guard let backup = result.backup?.path else { return check(false, "no backup") }
            check((backup as NSString).lastPathComponent.hasPrefix("saves.backup-") && result.restore != nil, backup)
            check(firstBlob(fx, dest) == "NEW" && firstBlob(fx, backup) == "OLD", "new in place, old backed up")
            check(fx.list(titleDir).count == 2, "\(fx.list(titleDir))")

            let aside = try Maintenance.restoreSaveBackup(backup: URL(fileURLWithPath: backup), root: fx.rootURL, environment: fx.env())
            check(firstBlob(fx, dest) == "OLD" && !fx.exists(backup), "old saves restored")
            check(aside.flatMap { firstBlob(fx, $0.path) } == "NEW", "replaced saves kept aside")
            expectError(.unsafePath, "restore from outside data_dir") {
                _ = try Maintenance.restoreSaveBackup(backup: URL(fileURLWithPath: src + "/saves"), root: fx.rootURL, environment: fx.env())
            }
        }

        try test("a taken backup name is never overwritten") {
            let fx = try Fixture()
            let titleDir = fx.data + "/639AA8DD"
            try makeSaves(fx, titleDir + "/saves", blobs: ["data": "OLD"])
            try fx.write(titleDir + "/saves.backup-FIXED/sentinel", "older backup")
            let src = fx.base + "/new/639AA8DD"
            try makeSaves(fx, src + "/saves", blobs: ["data": "NEW"])
            var calls = 0
            let result = try Maintenance.importSaves(source: URL(fileURLWithPath: src), root: fx.rootURL, environment: fx.env(),
                                                     overwriteConfirmed: true, nameSuffix: {
                                                         calls += 1
                                                         return calls <= 3 ? "FIXED" : "NEXT\(calls)"
                                                     })
            let backup = result.backup?.lastPathComponent ?? ""
            check(backup.hasPrefix("saves.backup-NEXT"), backup)
            check(fx.read(titleDir + "/saves.backup-FIXED/sentinel") == "older backup", "older backup intact")
            check(firstBlob(fx, titleDir + "/" + backup) == "OLD" && firstBlob(fx, titleDir + "/saves") == "NEW", "contents")
        }

        try test("a failed commit rolls back to the old saves") {
            let fx = try Fixture()
            let titleDir = fx.data + "/639AA8DD"
            try makeSaves(fx, titleDir + "/saves", blobs: ["data": "OLD"])
            let src = fx.base + "/new/639AA8DD"
            try makeSaves(fx, src + "/saves", blobs: ["data": "NEW"])
            var hookRan = false
            expectError(.io, "hook failure") {
                _ = try Maintenance.importSaves(source: URL(fileURLWithPath: src), root: fx.rootURL, environment: fx.env(),
                                                overwriteConfirmed: true, beforeCommit: {
                                                    hookRan = true
                                                    check(!fx.exists(titleDir + "/saves"), "old saves moved before the hook")
                                                    throw HookFailure()
                                                })
            }
            check(hookRan, "hook ran")
            check(firstBlob(fx, titleDir + "/saves") == "OLD", "old saves back")
            check(fx.list(titleDir) == ["saves"], "no staging or backup left: \(fx.list(titleDir))")
            expectError(.cancelled, "cancelled import") {
                _ = try Maintenance.importSaves(source: URL(fileURLWithPath: src), root: fx.rootURL, environment: fx.env(),
                                                overwriteConfirmed: true, isCancelled: { true })
            }
            check(firstBlob(fx, titleDir + "/saves") == "OLD" && fx.list(titleDir) == ["saves"], "cancel leaves nothing")
        }

        try test("race: a link planted in staging by the hook rolls back") {
            let fx = try Fixture()
            let titleDir = fx.data + "/639AA8DD"
            try makeSaves(fx, titleDir + "/saves", blobs: ["data": "OLD"])
            let src = fx.base + "/new/639AA8DD"
            try makeSaves(fx, src + "/saves", blobs: ["data": "NEW"])
            try fx.write(fx.base + "/outside/precious", "precious")
            expectError(.unsafePath, "link in staging after validation") {
                _ = try Maintenance.importSaves(source: URL(fileURLWithPath: src), root: fx.rootURL, environment: fx.env(),
                                                overwriteConfirmed: true, beforeCommit: {
                    let staging = fx.list(titleDir).first { $0.hasPrefix(".saves-import-staging-") }!
                    try fx.link(titleDir + "/" + staging + "/\(xuid)/evil", to: fx.base + "/outside")
                })
            }
            check(firstBlob(fx, titleDir + "/saves") == "OLD" && fx.list(titleDir) == ["saves"], "rolled back: \(fx.list(titleDir))")
            check(fx.read(fx.base + "/outside/precious") == "precious", "outside untouched")
        }

        try test("invalid save contents and unsafe paths are refused") {
            let fx = try Fixture()
            var n = 0
            /// A fresh `<base>/bad<n>/639AA8DD` holding valid saves, broken by `breakIt`.
            func refuse(_ kind: MaintenanceError.Kind, _ what: String, line: UInt = #line,
                        _ breakIt: (_ title: String, _ version: String) throws -> Void) throws {
                n += 1
                let title = fx.base + "/bad\(n)/639AA8DD"
                let version = try makeSaves(fx, title + "/saves")
                try breakIt(title, version)
                expectError(kind, what, line: line) {
                    _ = try Maintenance.importSaves(source: URL(fileURLWithPath: title), root: fx.rootURL,
                                                    environment: fx.env(), overwriteConfirmed: true)
                }
                check(!fx.exists(fx.data + "/639AA8DD"), "\(what): nothing written", line: line)
            }
            try refuse(.invalidSave, "empty saves") { t, _ in
                try fx.fm.removeItem(atPath: t + "/saves")
                try fx.dir(t + "/saves")
            }
            try refuse(.invalidSave, "no saves folder") { t, _ in try fx.fm.removeItem(atPath: t + "/saves") }
            try refuse(.invalidSave, "corrupt manifest") { _, v in try fx.write(v + "/manifest", Data([0xFF, 0xFF, 0xFF, 0x7F, 0x41])) }
            try refuse(.invalidSave, "truncated manifest") { _, v in
                try fx.write(v + "/manifest", manifest([container, "Display", "data", "meta"]).dropLast())
            }
            try refuse(.invalidSave, "manifest with one name") { _, v in try fx.write(v + "/manifest", manifest([container])) }
            try refuse(.invalidSave, "manifest that is not UTF-8") { _, v in
                try fx.write(v + "/manifest", Data([1, 0, 0, 0, 0xC3]) + manifest(["d", "a", "b"]))
            }
            try refuse(.invalidSave, "missing blob") { _, v in try fx.fm.removeItem(atPath: v + "/1") }
            try refuse(.invalidSave, "stray file in a version") { _, v in try fx.write(v + "/7", "x") }
            try refuse(.invalidSave, "version v01") { _, v in try fx.fm.moveItem(atPath: v, toPath: (v as NSString).deletingLastPathComponent + "/v01") }
            try refuse(.invalidSave, "version v0") { _, v in try fx.fm.moveItem(atPath: v, toPath: (v as NSString).deletingLastPathComponent + "/v0") }
            try refuse(.invalidSave, "unfinished version") { _, v in try fx.fm.moveItem(atPath: v, toPath: v + ".new") }
            try refuse(.invalidSave, "invalid container name") { _, v in
                try fx.write(v + "/manifest", manifest(["bad name!", "d", "data", "meta"]))
            }
            try refuse(.invalidSave, "folder of another container") { _, v in
                try fx.write(v + "/manifest", manifest(["other", "d", "data", "meta"]))
            }
            try refuse(.invalidSave, "lower-case user folder") { t, _ in
                try fx.fm.moveItem(atPath: t + "/saves/" + xuid, toPath: t + "/saves/000900000000000a")
            }
            try refuse(.invalidSave, "old layout container") { t, _ in try fx.write(t + "/saves/\(xuid)/default/legacy/blob", "x") }
            try refuse(.unsafePath, "link in the tree") { _, v in try fx.link(v + "/2", to: "/etc/hosts") }
            try refuse(.unsafePath, "link as the saves folder") { t, _ in
                try fx.fm.moveItem(atPath: t + "/saves", toPath: t + "/real")
                try fx.link(t + "/saves", to: t + "/real")
            }
            try refuse(.unsafePath, "FIFO in the tree") { _, v in check(mkfifo(v + "/fifo", 0o600) == 0, "mkfifo") }

            let notTitle = fx.base + "/639AA8D"
            try makeSaves(fx, notTitle + "/saves")
            expectError(.invalidSave, "folder that is not 8 hex") {
                _ = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: notTitle), root: fx.rootURL, environment: fx.env())
            }
            expectError(.unsafePath, "`..` in the source") {
                _ = try Maintenance.inspectSaveImport(source: URL(fileURLWithPath: fx.base + "/x/../bad1/639AA8DD"), root: fx.rootURL, environment: fx.env())
            }

            let good = fx.base + "/good/639AA8DD"
            try makeSaves(fx, good + "/saves")
            try fx.dir(fx.base + "/elsewhere")
            try fx.link(fx.data + "/639AA8DD", to: fx.base + "/elsewhere")
            expectError(.unsafePath, "linked title folder") {
                _ = try Maintenance.importSaves(source: URL(fileURLWithPath: good), root: fx.rootURL, environment: fx.env(), overwriteConfirmed: true)
            }
            try fx.fm.removeItem(atPath: fx.data + "/639AA8DD")
            try fx.dir(fx.data + "/639AA8DD")
            try fx.link(fx.data + "/639AA8DD/saves", to: fx.base + "/elsewhere")
            expectError(.unsafePath, "linked saves destination") {
                _ = try Maintenance.importSaves(source: URL(fileURLWithPath: good), root: fx.rootURL, environment: fx.env(), overwriteConfirmed: true)
            }
            check(fx.list(fx.base + "/elsewhere").isEmpty && fx.list(fx.data + "/639AA8DD") == ["saves"], "nothing written through links")
            try fx.fm.removeItem(atPath: fx.data + "/639AA8DD/saves")
            try makeSaves(fx, fx.data + "/639AA8DD/saves")
            expectError(.unsafePath, "import from the destination itself") {
                _ = try Maintenance.importSaves(source: URL(fileURLWithPath: fx.data + "/639AA8DD"), root: fx.rootURL, environment: fx.env(), overwriteConfirmed: true)
            }
        }

        print("all \(count) maintenance tests passed")
    }
}
