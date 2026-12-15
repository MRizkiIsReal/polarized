// swiftc tools/macos/{launcher/Launch,tests/Launcher}.swift -o target/test-launcher && target/test-launcher
import Foundation

@main
struct LauncherTests {
    static func main() throws {
        let big: UInt64 = 24 << 30
        let small: UInt64 = 16 << 30
        precondition(Settings.validCustomKey("WINMAC_OVERRIDE_2"))
        precondition(!Settings.validCustomKey("WINMAC_BAD; echo"))
        precondition(!Settings.validCustomKey("PATH"))
        let fm = FileManager.default
        let temp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let repo = temp.appendingPathComponent("Test repo")
        let scripts = repo.appendingPathComponent("tools/macos")
        try fm.createDirectory(at: scripts, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: temp) }
        for file in ["repro-native.sh", "play-main-mac.sh", "rays-compute.sh", "rays.sh"] {
            try fm.copyItem(at: URL(fileURLWithPath: "tools/macos/" + file), to: scripts.appendingPathComponent(file))
        }
        let stub = scripts.appendingPathComponent("winmac.sh")
        try """
        #!/bin/bash
        printf '%s\\n' "$@" "$WINMAC_GAME_DIR" "$WINMAC_KEYS" "$WINMAC_BVH_BRANCH" "$WINMAC_METAL_HITCH_MS"
        """.write(to: stub, atomically: true, encoding: .utf8)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: stub.path)
        let exe = temp.appendingPathComponent("Player's Game.exe")
        try Data().write(to: exe)
        var settings = Settings(exe: exe.path, folder: temp.path)
        precondition(settings.environment["WINMAC_PREWARM"] == nil)
        settings.values["WINMAC_PREWARM"] = "only"
        precondition(settings.process(root: repo).environment?["WINMAC_PREWARM"] == "only")
        settings.values["WINMAC_PREWARM"] = nil
        let aspect = "WINMAC_METAL_ASPECT_16_9"
        precondition(settings.environment(physicalMemory: big)[aspect] == nil)
        settings.extra[aspect] = "0"
        settings.migrateAspectRatio()
        precondition(settings.extra[aspect] == nil && settings.values[aspect] == "0")
        precondition(settings.process(root: repo, physicalMemory: big).environment?[aspect] == "0")
        precondition(settings.command(physicalMemory: big).contains("WINMAC_METAL_ASPECT_16_9='0'"))
        settings.values[aspect] = nil
        settings.extra[aspect] = "1"
        settings.migrateAspectRatio()
        precondition(settings.extra[aspect] == nil && settings.environment(physicalMemory: big)[aspect] == nil)
        precondition(settings.problem(root: repo) == nil)
        settings.folder = repo.path
        precondition(settings.problem(root: repo) != nil)
        settings.folder = temp.path
        settings.values = ["WINMAC_KEYS": "", "RAYS": "compute", "WINMAC_CONSOLE": "series-x",
                           "WINMAC_BVH_BRANCH": "4", "WINMAC_FIDELITYFX_METALFX": "spatial", "WINMAC_METALFX_FG": "1"]
        settings.keepLog = true
        settings = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(settings))
        precondition(settings.environment(physicalMemory: big)["WINMAC_METALFX_FG"] == nil)
        func run(_ p: Process) throws -> String {
            let pipe = Pipe()
            p.standardOutput = pipe
            try p.run()
            let output = pipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            precondition(p.terminationStatus == 0)
            return String(decoding: output, as: UTF8.self)
        }
        let setup = repo.appendingPathComponent("setup.sh")
        try """
        [[ -f ./tools/macos/winmac.sh ]] || exit 1
        printf '%s\\n' "$GPTK_DMG" "$WINMAC_SKIP_LAUNCHER_BUILD"
        """.write(to: setup, atomically: true, encoding: .utf8)
        let image = temp.appendingPathComponent("Player's Toolkit.dmg")
        let install = try run(Settings.setupProcess(root: repo, dmg: image))
        precondition(install == "\(image.path)\n1\n", install)
        let actual = try run(settings.process(root: repo, physicalMemory: big))
        let wine = "Z:" + exe.path.replacingOccurrences(of: "/", with: "\\")
        precondition(actual == "run\n--execute\n\(wine)\n--console\nseries-x\n\(settings.environment(physicalMemory: big)["WINMAC_GAME_DIR"]!)\n\n4\n100\n", actual)
        let copy = Process()
        copy.currentDirectoryURL = repo
        copy.executableURL = URL(fileURLWithPath: "/bin/bash")
        copy.arguments = ["-c", settings.command(physicalMemory: big)]
        let pasted = try run(copy)
        precondition(actual == pasted)
        // Old preferences may still select the retired launcher backend.
        var legacy = try JSONSerialization.jsonObject(with: JSONEncoder().encode(settings)) as! [String: Any]
        legacy["metal"] = false
        legacy["extra"] = ["WINMAC_GPU": "d3dmetal"]
        let restored = try JSONDecoder().decode(Settings.self, from: JSONSerialization.data(withJSONObject: legacy))
        precondition(restored.arguments == ["tools/macos/repro-native.sh", exe.path])
        precondition(restored.process(root: repo, physicalMemory: big).environment?["WINMAC_GPU"] == "metal")
        precondition(restored.command(physicalMemory: big).contains("WINMAC_GPU='metal'"))
        precondition(restored.environment(physicalMemory: big)["RAYS"] == "compute" && restored.keepLog)
        // Exercise real shader discovery with the project sources and a stub game.
        let pack = URL(fileURLWithPath: "shaders/replace", isDirectory: true)
        try fm.createDirectory(at: repo.appendingPathComponent("shaders"), withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: repo.appendingPathComponent("shaders/replace"), withDestinationURL: pack)
        try """
        #!/bin/bash
        printf '%s\\n' "$RAYS" "$RAYS_PLUS" "$WINMAC_METAL_RT" "$WINMAC_RAY_SKIP" "$WINMAC_SHADER_REPLACE"
        """.write(to: stub, atomically: false, encoding: .utf8)
        settings.values["RAYS"] = "1"
        settings.values["RAYS_PLUS"] = "0"
        settings.extra = ["WINMAC_SHADER_REPLACE": "off", "WINMAC_SHADER_REPLACE_DIR": "/missing",
                          "WINMAC_METAL_RT": "0", "WINMAC_RAY_SKIP": "shadow"]
        let hardware = try run(settings.process(root: repo, physicalMemory: big))
        let lines = hardware.components(separatedBy: "\n")
        precondition(Array(lines.prefix(4)) == ["1", "1", "only", "0"])
        let hashes = Set(lines[4].components(separatedBy: ","))
        for dir in [pack, pack.appendingPathComponent("rt")] {
            for name in try fm.contentsOfDirectory(atPath: dir.path) where name.hasSuffix(".compute.hlsl") {
                precondition(hashes.contains(String(name.prefix(16))))
            }
        }
        precondition(hashes.count >= 72)
        let hardwareCopy = Process()
        hardwareCopy.currentDirectoryURL = repo
        hardwareCopy.executableURL = URL(fileURLWithPath: "/bin/bash")
        hardwareCopy.arguments = ["-c", settings.command(physicalMemory: big)]
        hardwareCopy.environment = Settings.baseEnvironment.merging(settings.extra) { _, override in override }
        let copiedHardware = try run(hardwareCopy)
        precondition(copiedHardware == hardware)
        settings.values["RAYS"] = "0"
        precondition(settings.environment(physicalMemory: big)["RAYS_PLUS"] == nil)
        precondition(settings.environment(physicalMemory: big)["WINMAC_SHADER_REPLACE"] == "off")
        settings.extra = [:]
        let fill = try run(settings.process(root: repo, physicalMemory: big))
        precondition(fill == "0\n\n0\nresolve,activate,shadow\n0\n")
        settings.values["RAYS"] = "compute"
        let compute = try run(settings.process(root: repo, physicalMemory: big))
        precondition(compute.hasPrefix("compute\n\n\n0\n") && compute.split(separator: ",").count == 8)
        try """
        #!/bin/bash
        echo "$WINMAC_UPSCALER_MODE"
        """.write(to: stub, atomically: false, encoding: .utf8)
        settings = Settings(exe: exe.path, folder: temp.path)
        let launch = settings.process(root: repo, physicalMemory: big)
        launch.environment?.removeValue(forKey: renderQuality.id)
        let mode = try run(launch)
        precondition(mode == "balanced\n")
        for override in ["quality", "60%"] {
            settings.values[renderQuality.id] = override
            let explicit = try run(settings.process(root: repo, physicalMemory: big))
            precondition(explicit == override + "\n")
        }
        try newTests(fm: fm, temp: temp, repo: repo, stub: stub, exe: exe, big: big, small: small, run: run)
        print("Launcher tests passed with \(hashes.count) hardware replacements")
    }

    static func shell(_ path: String, _ args: [String]) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        try p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        precondition(p.terminationStatus == 0, "\(path) \(args)")
        return String(decoding: data, as: UTF8.self)
    }

    // Text of metal-bridge.sh from `start` up to (not including) the first `end` after it.
    static func slice(_ text: String, from start: String, to end: String) -> String {
        let a = text.range(of: start)!
        return String(text[a.lowerBound...][..<text[a.lowerBound...].range(of: end)!.lowerBound])
    }

    static func newTests(fm: FileManager, temp: URL, repo: URL, stub: URL, exe: URL, big: UInt64, small: UInt64,
                         run: (Process) throws -> String) throws {
        let fg26 = Settings(exe: exe.path, folder: temp.path).fgSupported
        func make(_ values: [String: String] = [:], extra: [String: String] = [:]) -> Settings {
            var s = Settings(exe: exe.path, folder: temp.path)
            s.values = values
            s.extra = extra
            return s
        }

        // 1. Defaults at 16 GiB or less, and the unchanged preset file.
        precondition(Settings.constrainedMemoryLimit == 17179869184)
        precondition(Settings.isConstrainedMemory(small) && Settings.isConstrainedMemory(small - 1))
        precondition(!Settings.isConstrainedMemory(small + 1) && !Settings.isConstrainedMemory(24 << 30))
        precondition(Settings.isConstrainedMemory() == (ProcessInfo.processInfo.physicalMemory <= small))
        let d = make().environment(physicalMemory: small)
        precondition(d["WINMAC_SET"] == "16gb" && d["WINMAC_GPU"] == "metal" && d["WINMAC_CONSOLE"] == "series-s")
        precondition(d["RAYS"] == "0" && d["WINMAC_OUTPUT"] == "1920x1080" && d["WINMAC_UPSCALER_MODE"] == "balanced")
        precondition(make().environment == make().environment(physicalMemory: ProcessInfo.processInfo.physicalMemory))
        // The RAM-aware methods default to this Mac's memory, so the new calls work without an argument.
        let host = make(["WINMAC_OUTPUT": "2560x1440", "WINMAC_CONSOLE": "series-x"])
        precondition(host.environment() == host.environment && host.command() == host.command)
        precondition(host.active().map(\.id) == host.active.map(\.id))
        precondition(host.supportsOutput("2560x1440") == host.supportsOutput("2560x1440", physicalMemory: ProcessInfo.processInfo.physicalMemory))
        precondition(host.allowsChoice(option: quick[0], value: "series-x") == !Settings.isConstrainedMemory())
        precondition(host.process(root: repo).environment?["WINMAC_CONSOLE"] == host.environment["WINMAC_CONSOLE"])
        if Settings.isConstrainedMemory() { precondition(host.environment()["WINMAC_CONSOLE"] == "series-s") }
        let hash = try shell("/usr/bin/shasum", ["-a", "256", "tools/macos/sets/16gb.txt"])
        precondition(hash.hasPrefix("352d18be1892c0949334fe0a882538438ac92e0b4fc47cd463b2d186e24c96cb"), hash)
        precondition(make(["WINMAC_SET": ""]).environment(physicalMemory: small)["WINMAC_SET"] == "")
        precondition(make(["WINMAC_SET": ""]).command(physicalMemory: small).contains("WINMAC_SET=''"))
        for rays in ["1", "compute", "hybrid"] {
            let saved = make(["RAYS": rays], extra: ["WINMAC_METAL_RT": "only", "WINMAC_BVH_BUILDER": "1"])
            precondition(saved.environment(physicalMemory: small)["RAYS"] == "0")
            precondition(!saved.allowsChoice(option: quick[2], value: rays, physicalMemory: small))
            precondition(saved.environment(physicalMemory: big)["RAYS"] == rays)
        }
        for mode in ["quality", "59%", "66%"] {
            precondition(make(["WINMAC_UPSCALER_MODE": mode]).environment(physicalMemory: small)["WINMAC_UPSCALER_MODE"] == mode)
        }
        for size in ["1280x720", "1664x936", "1920x1080"] {
            let s = make(["WINMAC_OUTPUT": size])
            precondition(s.environment(physicalMemory: small)["WINMAC_OUTPUT"] == size && s.supportsOutput(size, physicalMemory: small))
        }
        precondition(make(["WINMAC_SET": "16gb"]).active(physicalMemory: small).contains { $0.id == "WINMAC_SET" })

        // 2. Series S is forced at 16 GiB or less: saved value, Advanced override and parent shell.
        let series = make(["WINMAC_CONSOLE": "series-x", "WINMAC_OUTPUT": "3840x2160"], extra: ["WINMAC_CONSOLE": "series-x"])
        precondition(series.environment(physicalMemory: small)["WINMAC_CONSOLE"] == "series-s")
        precondition(series.environment(physicalMemory: small)["WINMAC_OUTPUT"] == "1920x1080")
        precondition(series.command(physicalMemory: small).contains("WINMAC_CONSOLE='series-s'"))
        for size in ["2560x1440", "3840x2160"] {
            precondition(!series.supportsOutput(size, physicalMemory: small))
            precondition(!series.allowsChoice(option: quick[1], value: size, physicalMemory: small))
            precondition(make(extra: ["WINMAC_OUTPUT": size]).environment(physicalMemory: small)["WINMAC_OUTPUT"] == "1920x1080")
            precondition(series.allowsChoice(option: quick[1], value: size, physicalMemory: big))
        }
        precondition(!series.allowsChoice(option: quick[0], value: "series-x", physicalMemory: small))
        precondition(series.allowsChoice(option: quick[0], value: "series-x", physicalMemory: big))
        setenv("WINMAC_CONSOLE", "series-x", 1)
        defer { unsetenv("WINMAC_CONSOLE") }
        try """
        #!/bin/bash
        printf '%s\\n' "$@" "${WINMAC_SET-unset}" "${WINMAC_GPU-unset}" "${WINMAC_CONSOLE-unset}" "${RAYS-unset}" "${WINMAC_OUTPUT-unset}"
        """.write(to: stub, atomically: false, encoding: .utf8)
        let wine = "Z:" + exe.path.replacingOccurrences(of: "/", with: "\\")
        let want = "run\n--execute\n\(wine)\n--console\nseries-s\n16gb\nmetal\nseries-s\n0\n1920x1080\n"
        let forced = try run(series.process(root: repo, physicalMemory: small))
        precondition(forced == want, forced)
        let pasted = Process()
        pasted.currentDirectoryURL = repo
        pasted.executableURL = URL(fileURLWithPath: "/bin/bash")
        pasted.arguments = ["-c", series.command(physicalMemory: small)]
        let copied = try run(pasted)
        precondition(copied == want, copied)

        // 3. More than 16 GiB behaves as 6feb802 did.
        let plain = make().environment(physicalMemory: big)
        for key in ["WINMAC_SET", "WINMAC_CONSOLE", "RAYS", "WINMAC_OUTPUT", "WINMAC_UPSCALER_MODE"] { precondition(plain[key] == nil, key) }
        precondition(plain["WINMAC_GPU"] == "metal")
        let wide = make(["WINMAC_CONSOLE": "series-x", "WINMAC_OUTPUT": "3840x2160"])
        precondition(wide.environment(physicalMemory: big)["WINMAC_CONSOLE"] == "series-x")
        precondition(wide.environment(physicalMemory: big)["WINMAC_OUTPUT"] == "3840x2160")
        precondition(wide.supportsOutput("2560x1440", physicalMemory: big))
        precondition(!make().supportsOutput("2560x1440", physicalMemory: big))
        precondition(make(["WINMAC_SET": "16gb"]).environment(physicalMemory: big)["WINMAC_SET"] == "16gb")

        // 4. Frame generation.
        func fg(_ values: [String: String] = [:], extra: [String: String] = [:]) -> (String?, String?) {
            let e = make(values, extra: extra).environment(physicalMemory: big)
            return (e["WINMAC_FG_MODE"], e["WINMAC_METALFX_FG"])
        }
        func same(_ a: (String?, String?), _ b: (String?, String?), _ note: String) { precondition(a == b, "\(note): \(a)") }
        if fg26 {
            let key = "WINMAC_FG_MODE"
            same(fg([key: "0"]), ("", "0"), "off")
            same(fg([key: "off"]), ("", "0"), "off word")
            same(fg([key: "metalfx"]), ("", "1"), "metalfx")
            same(fg([key: "1"]), ("", "1"), "metalfx 1")
            same(fg([key: "mvfg2x"]), ("mvfg2x", "0"), "2x")
            same(fg([key: "mvfg3x"]), ("mvfg3x", "0"), "3x")
            same(fg(), ("", "1"), "default is MetalFX and clears the mode")
            same(fg(["WINMAC_METALFX_FG": "0"]), ("", "0"), "legacy off")
            same(fg(["WINMAC_METALFX_FG": "1"]), ("", "1"), "legacy on")
            same(fg(["WINMAC_METALFX_FG": "1"], extra: [key: "mvfg4x"]), ("mvfg4x", "0"), "extra 4x beats legacy on")
            same(fg(["WINMAC_METALFX_FG": "1"], extra: [key: "2x"]), ("mvfg2x", "0"), "extra 2x")
            same(fg([key: "mvfg3x"], extra: ["WINMAC_METALFX_FG": "1"]), ("", "1"), "extra on beats saved mode")
            same(fg(extra: ["WINMAC_METALFX_FG": "1", key: "mvfg4x"]), ("mvfg4x", "0"), "extra both")
            same(fg([key: "metalfx"], extra: [key: "bogus"]), ("", "1"), "unknown extra ignored")
            for mode in [nil, "0", "metalfx", "mvfg2x", "mvfg3x"] {
                for legacy in [nil, "0", "1"] {
                    for extraMode in [nil, "mvfg4x", "3x", "0"] {
                        var saved: [String: String] = [:]
                        saved[key] = mode
                        saved["WINMAC_METALFX_FG"] = legacy
                        var over: [String: String] = [:]
                        over[key] = extraMode
                        let r = fg(saved, extra: over)
                        if let m = r.0, m.hasPrefix("mvfg") { precondition(r.1 == "0", "double \(mode ?? "-") \(legacy ?? "-") \(extraMode ?? "-")") }
                    }
                }
            }
            func clean(_ values: [String: String]) -> Bool {
                make(values).active(physicalMemory: big).contains { $0.id == "WINMAC_METALFX_FG_CLEAN" }
            }
            precondition(clean([:]) && clean([key: "metalfx"]))
            precondition(!clean([key: "0"]) && !clean([key: "mvfg2x"]) && !clean([key: "mvfg3x"]) && !clean(["WINMAC_METALFX_FG": "0"]))
            precondition(make([key: "mvfg2x"]).active(physicalMemory: big).contains { $0.id == key })
            // A parent shell mode cannot add a second one, in the process or in the copied command.
            setenv(key, "mvfg3x", 1)
            let inherited = make().process(root: repo, physicalMemory: big).environment!
            precondition(inherited[key] == "" && inherited["WINMAC_METALFX_FG"] == "1")
            precondition(make().command(physicalMemory: big).contains("WINMAC_FG_MODE='' ") && make().command().contains("WINMAC_METALFX_FG='1' "))
            let cleared = make([key: "0"]).process(root: repo, physicalMemory: big).environment!
            precondition(cleared[key] == "" && cleared["WINMAC_METALFX_FG"] == "0")
            unsetenv(key)
        }
        for values in [["WINMAC_FIDELITYFX_METALFX": "spatial", "WINMAC_FG_MODE": "mvfg2x"],
                       ["WINMAC_FIDELITYFX_METALFX": "bilinear", "WINMAC_METALFX_FG": "1"]] {
            let s = make(values, extra: ["WINMAC_FG_MODE": "mvfg4x", "WINMAC_METALFX_FG": "1"])
            let e = s.environment(physicalMemory: big)
            precondition(e["WINMAC_FG_MODE"] == nil && e["WINMAC_METALFX_FG"] == nil)
            precondition(!s.active(physicalMemory: big).contains { $0.id.hasPrefix("WINMAC_METALFX_FG") || $0.id == "WINMAC_FG_MODE" })
        }
        let fgOption = display.first { $0.id == "WINMAC_FG_MODE" }!
        precondition(fgOption.choices.map(\.0) == ["0", "metalfx", "mvfg2x", "mvfg3x"])
        precondition(fgOption.defaultLabel == "MetalFX (default)")
        precondition(!allOptions.contains { $0.id == "WINMAC_METALFX_FG" })

        // Old preferences: migrated, and still understood before they are migrated.
        var old = make(["WINMAC_METALFX_FG": "0"], extra: ["WINMAC_FG_MODE": "3x", "WINMAC_METAL_ASPECT_16_9": "0"])
        let json = try JSONEncoder().encode(old)
        if fg26 { same(fg(["WINMAC_METALFX_FG": "0"], extra: ["WINMAC_FG_MODE": "3x"]), ("mvfg3x", "0"), "unmigrated JSON") }
        old = try JSONDecoder().decode(Settings.self, from: json)
        old.migrateLegacySettings()
        precondition(old.values["WINMAC_METALFX_FG"] == nil && old.values["WINMAC_FG_MODE"] == "mvfg3x")
        precondition(old.extra["WINMAC_FG_MODE"] == nil && old.values["WINMAC_METAL_ASPECT_16_9"] == "0")
        for (before, after) in [("0", "0"), ("1", "metalfx")] {
            var s = make(["WINMAC_METALFX_FG": before])
            s.migrateLegacySettings()
            precondition(s.values["WINMAC_FG_MODE"] == after && s.values["WINMAC_METALFX_FG"] == nil)
        }
        for (before, after) in [("2x", "mvfg2x"), ("mvfg2x", "mvfg2x"), ("3x", "mvfg3x"), ("mvfg3x", "mvfg3x")] {
            var s = make(["WINMAC_METALFX_FG": "1"], extra: ["WINMAC_FG_MODE": before])
            s.migrateLegacySettings()
            precondition(s.values["WINMAC_FG_MODE"] == after && s.extra["WINMAC_FG_MODE"] == nil)
        }
        var four = make(extra: ["WINMAC_FG_MODE": "mvfg4x"])
        four.migrateLegacySettings()
        precondition(four.extra["WINMAC_FG_MODE"] == "mvfg4x" && four.values["WINMAC_FG_MODE"] == nil)

        // The real parser: clang builds mvfg_mode() and the WINMAC_METALFX_FG read from metal-bridge.sh.
        let bridge = try String(contentsOfFile: "tools/macos/metal-bridge.sh", encoding: .utf8)
        let mode = slice(bridge, from: "static int mvfg_mode(void)", to: "\n}\n") + "\n}\n"
        let initBody = slice(bridge, from: "    const char *fg = getenv(\"WINMAC_METALFX_FG\");", to: "\n}\n")
        precondition(initBody.contains("mvfg_mode() ||"))
        let source = """
        #include <stdio.h>
        #include <stdlib.h>
        #include <string.h>
        #include <strings.h>
        static int mfx_fg_ok = 1, mfx_fg_env, mfx_fg_enabled, mfx_fg_mtl4_ok, fg_mv_scale_custom;
        static float fg_mv_sx = 1.0f, fg_mv_sy = 1.0f;
        \(mode)
        static void mfx_fg_init_once(void)
        {
        \(initBody)
        }
        int main(void)
        {
            mfx_fg_init_once();
            const char *fg = getenv("WINMAC_METALFX_FG");
            int fgenv = fg && fg[0] && strcmp(fg, "0") && strcasecmp(fg, "false") && strcasecmp(fg, "off");
            int mvfg = mvfg_mode() && mfx_fg_ok;
            printf("mvfg=%d capture=%d interpolator=%d fgenv=%d\\n", mvfg_mode(), mfx_fg_enabled, !mvfg && mfx_fg_enabled, fgenv);
            return 0;
        }
        """
        let cfile = temp.appendingPathComponent("fg.c")
        let harness = temp.appendingPathComponent("fg-harness")
        try source.write(to: cfile, atomically: true, encoding: .utf8)
        _ = try shell("/usr/bin/clang", ["-O0", "-o", harness.path, cfile.path])
        try "#!/bin/bash\nexec '\(harness.path)' 2>/dev/null\n".write(to: stub, atomically: false, encoding: .utf8)
        if fg26 {
            let expected = [("0", "mvfg=0 capture=0 interpolator=0 fgenv=0"), ("metalfx", "mvfg=0 capture=1 interpolator=1 fgenv=1"),
                            ("mvfg2x", "mvfg=2 capture=1 interpolator=0 fgenv=0"), ("mvfg3x", "mvfg=3 capture=1 interpolator=0 fgenv=0")]
            for (value, line) in expected {
                setenv("WINMAC_FG_MODE", "mvfg4x", 1)
                let out = try run(make(["WINMAC_FG_MODE": value]).process(root: repo, physicalMemory: big))
                unsetenv("WINMAC_FG_MODE")
                precondition(out == line + "\n", "\(value): \(out)")
            }
            // Default settings with a parent shell that exports a mode, through Process and through the
            // copied command run by bash, with play-main-mac.sh adding its own WINMAC_METALFX_FG default.
            func pastedRun(_ s: Settings, _ memory: UInt64, parent: [String: String]) throws -> String {
                let p = Process()
                p.currentDirectoryURL = repo
                p.executableURL = URL(fileURLWithPath: "/bin/bash")
                p.arguments = ["-c", s.command(physicalMemory: memory)]
                var env = Settings.baseEnvironment
                env.removeValue(forKey: "WINMAC_METALFX_FG")
                p.environment = env.merging(parent) { _, new in new }
                return try run(p)
            }
            for parent in ["mvfg2x", "mvfg3x", "3x"] {
                setenv("WINMAC_FG_MODE", parent, 1)
                unsetenv("WINMAC_METALFX_FG")
                for memory in [small, big] {
                    let none = try run(make().process(root: repo, physicalMemory: memory))
                    precondition(none == "mvfg=0 capture=1 interpolator=1 fgenv=1\n", "process \(parent): \(none)")
                    let pasted = try pastedRun(make(), memory, parent: ["WINMAC_FG_MODE": parent])
                    precondition(pasted == none, "command \(parent): \(pasted)")
                }
                unsetenv("WINMAC_FG_MODE")
            }
            for (value, line) in expected {
                let pasted = try pastedRun(make(["WINMAC_FG_MODE": value]), small, parent: ["WINMAC_FG_MODE": "mvfg4x", "WINMAC_METALFX_FG": "1"])
                precondition(pasted == line + "\n", "command \(value): \(pasted)")
            }
        }
        // Why both switches are sent: the mode alone leaves play-main-mac.sh's default METALFX_FG=1 beside it,
        // and the word metalfx is not a mode.
        func harnessRun(_ env: [String: String]) throws -> String {
            let p = Process()
            p.executableURL = harness
            p.environment = env
            p.standardError = FileHandle.nullDevice
            return try run(p)
        }
        let doubled = try harnessRun(["WINMAC_FG_MODE": "mvfg2x", "WINMAC_METALFX_FG": "1"])
        precondition(doubled == "mvfg=2 capture=1 interpolator=0 fgenv=1\n", doubled)
        let literal = try harnessRun(["WINMAC_FG_MODE": "metalfx"])
        precondition(literal.hasPrefix("mvfg=0 "), literal)

        // 5. No frame rate claims in any title, label or hint.
        let claim = try NSRegularExpression(pattern: "fps|frames? per second|faster|doubl", options: .caseInsensitive)
        func clean(_ text: String) { precondition(claim.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) == nil, text) }
        for option in allOptions {
            clean(option.name)
            clean(option.hint)
            clean(option.defaultLabel)
            for memory in [small, big] { clean(Settings.defaultLabel(for: option, physicalMemory: memory)) }
            for choice in option.choices { clean(choice.1) }
        }
        for rays in ["0", "1", "compute", "hybrid"] { clean(make(["RAYS": rays]).lightingHint) }
        clean(make().lightingHint)

        // 6. Managed keys.
        for key in Set(allOptions.map(\.id)) { precondition(Settings.managedKeys.contains(key), key) }
        for key in ["WINMAC_METALFX_FG", "WINMAC_FG_MODE", "WINMAC_GAME_DIR", "WINMAC_TITLE_PROFILE", "WINMAC_GPU", "WINMAC_GAME_EXE"] {
            precondition(Settings.managedKeys.contains(key), key)
        }

        // 7. Setup process and PATH.
        let setup = repo.appendingPathComponent("setup.sh")
        try "printf '%s\\n' \"$GPTK_DMG\" \"$WINMAC_SKIP_LAUNCHER_BUILD\"\n".write(to: setup, atomically: true, encoding: .utf8)
        let odd = temp.appendingPathComponent("Player's \"Toolkit\" $HOME.dmg")
        let withDmg = try run(Settings.setupProcess(root: repo, dmg: odd))
        precondition(withDmg == "\(odd.path)\n1\n", withDmg)
        setenv("GPTK_DMG", "/leak/parent.dmg", 1)
        let withoutDmg = try run(Settings.setupProcess(root: repo, dmg: nil))
        precondition(withoutDmg == "\n1\n", withoutDmg)
        precondition(Settings.setupProcess(root: repo, dmg: nil).environment?["GPTK_DMG"] == nil)
        unsetenv("GPTK_DMG")
        let head = "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/Users/me/.cargo/bin:"
        let kept = Settings.buildBaseEnvironment(from: ["PATH": "/opt/x/bin:/bin", "HOME": "/Users/me"], home: "/Users/me")
        precondition(kept["PATH"] == head + "/opt/x/bin:/bin" && kept["HOME"] == "/Users/me")
        for env in [["PATH": ""], [:]] as [[String: String]] {
            let path = Settings.buildBaseEnvironment(from: env, home: "/Users/me")["PATH"]!
            precondition(path == head + "/usr/bin:/bin:/usr/sbin:/sbin" && !path.hasSuffix(":"), path)
        }
        print("New launcher tests passed")
    }
}
