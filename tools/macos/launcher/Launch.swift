import Foundation

struct Option: Identifiable {
    let id: String
    let name: String
    let choices: [(String, String)]
    let hint: String
    var defaultLabel: String { Settings.defaultLabel(for: self) }
    init(_ key: String, _ name: String, _ values: String = "1:On|0:Off", _ hint: String = "") {
        id = ["RAYS", "RAYS_PLUS"].contains(key) ? key : "WINMAC_" + key
        self.name = name
        self.hint = hint
        choices = values.components(separatedBy: "|").map {
            let parts = $0.components(separatedBy: ":")
            return (parts[0], parts.last!)
        }
    }
}

let quick = [
    Option("CONSOLE", "Console profile", "series-x:Series X (not tested)", "Series X needs more than 16 GB of memory. Macs with 16 GB or less always use Series S."),
    Option("OUTPUT", "Output size", "1280x720:1280 × 720|1664x936:1664 × 936|1920x1080:1920 × 1080|2560x1440:2560 × 1440|3840x2160:3840 × 2160", "Series S outputs 1920 × 1080. Larger sizes need Series X on a Mac with more than 16 GB."),
    Option("RAYS", "Lighting", "0:No rays (fill)|1:Hardware rays|compute:Compute rays|hybrid:Hybrid (experimental)")
]
let renderQuality = Option("UPSCALER_MODE", "Render quality",
    "quality:Quality|" + (59...66).map { "\($0)%" }.joined(separator: "|"),
    "Balanced (58%) is the default. Quality uses the game’s original render size.")
let display = [
    renderQuality,
    Option("FIDELITYFX_METALFX", "Upscaler", "temporal:MetalFX temporal|spatial:MetalFX spatial|bilinear:Bilinear|0:Game"),
    Option("FG_MODE", "Frame generation", "0:Off|metalfx:MetalFX|mvfg2x:MVFG 2x|mvfg3x:MVFG 3x",
           "Requires macOS 26 and MetalFX temporal. MetalFX interpolates one frame. MVFG warps frames from motion vectors. Only one mode runs at a time."),
    Option("METALFX_FG_CLEAN", "Motion clean-up"),
    Option("FG_PACE_GPU", "MVFG pacing source", "1:GPU completion cadence|0:Present interval", "Paces MVFG batches from GPU completion time rather than wall-clock present intervals."),
    Option("FPS_CAP", "Frame rate cap", "15|20|23|30", "Spaces the real frames evenly so frame generation stays smooth. 20 and 30 divide 120 Hz exactly."),
    Option("METAL_DISPLAY_SYNC", "Display sync (vsync)", "1:On (no tearing)|0:Off (unlocked)", "Waits for display refresh to prevent tearing. Off lowers present wait."),
    Option("METAL_FULLSCREEN", "Fullscreen", "1:On|0:Off", "Enters native macOS fullscreen when the game window opens."),
    Option("METAL_ASPECT_16_9", "Aspect ratio", "0:Stretch to fill", "Fit keeps the picture in proportion with black bars where needed. Stretch fills the window or fullscreen display."),
    Option("METAL_PRESENT_FILTER", "Scaling filter", "nearest:Nearest|linear:Linear|metalfx:MetalFX"),
    Option("METAL_RETINA", "Retina resolution", "1:On|0:Off", "Try Off if the window stays black."),
    Option("METAL_AF_MIN", "Anisotropic filtering floor", "4:4×|8:8×|16:16×", "Minimum AF for non-comparison mipmapped samplers. Off uses the game's own filtering."),
    Option("PREWARM", "Shader cache", "1:Rescan before launch|only:Prepare only|0:Off",
           "Shaders are translated before the game starts (once; later launches skip it). Metal builds pipelines during play."),
    Option("METAL_FPS_OVERLAY", "Frame rate and pipeline progress"),
    Option("METAL_HUD_SCALE", "Counter size", "1|2|3|4|5|6"),
    Option("SETTINGS_MENU", "In-game settings (F10)")
]
func percentages(_ low: Int) -> String {
    stride(from: low, through: 150, by: 10).map { "\(Double($0)/100):\($0)%" }.joined(separator: "|")
}
let world = [
    Option("CROWD_DENSITY", "Crowds", percentages(0)),
    Option("TRAFFIC_DENSITY", "Traffic", percentages(0)),
    Option("DRAW_SCALE", "Draw distance", percentages(20))
]
let inputOptions = [
    Option("KEYS", "Press Enter on startup", ":Off", "By default, presses Enter after 20, 30 and 40 seconds."),
    Option("KEYMAP", "Keyboard layout", "pc:PC|legacy:Legacy"),
    Option("MOUSE_PAD", "Mouse look"),
    Option("MOUSE_SENS", "Mouse speed", "0.5|0.75|1|1.25|1.5|1.75|2|2.5|3"),
    Option("MOUSE_DEADZONE", "Mouse dead zone", "0|0.05|0.1|0.15|0.2|0.25|0.3"),
    Option("STEER_RAMP", "Gradual steering"),
    Option("STICK_DEADZONE", "Stick dead zone", "0|0.05|0.1|0.15|0.2|0.25|0.3"),
    Option("PAD_RUMBLE", "Controller vibration"),
    Option("INPUT_POLL_MS", "Input poll interval", "2:2 ms (500 Hz)|4:4 ms (250 Hz)|8:8 ms (default)|16:16 ms", "Host polling interval for mouse look, keyboard and controller input.")
]
let memoryOptions = [
    Option("SET", "Memory preset", "16gb:16 GB Mac|:Off", "On by default on Macs with 16 GB of memory or less. Off skips it for experiments."),
    Option("METAL_TEX_MIP_DROP", "Texture levels to skip", "0|1|2|3", "Higher values save memory and soften textures."),
    Option("METAL_BUDGET_GB", "Metal budget (GB)", (4...48).map(String.init).joined(separator: "|")),
    Option("METAL_GOVERNOR", "Release unused textures"),
    Option("METAL_AMBIENT_SHADE_UNROLL", "Paired ambient samples", "1:On|0:Off", "Processes two ambient occlusion samples per loop iteration without changing pixel output."),
    Option("PACKET_WINDOW", "Wider Metal batch merging", "1:On|0:Off", "Raises the Metal command batch merge threshold under queue backlog."),
    Option("TRIM_DEFER", "Defer busy mip cache check", "1:On|0:Off", "Defers submission-time mip cache trim up to 3 times when the mip store lock is busy."),
    Option("METAL_PRESENT_DEPTH", "Presents in flight", "1:1 (minimum queue)|2:2 (overlap encode)|3:3", "Number of queued presents allowed on the Metal submit worker. Default 1 minimizes input latency."),
    Option("METAL_NO_APP_NAP", "Prevent App Nap"),
    Option("METAL_NO_CACHE", "Bypass shader cache"),
    Option("DIAGNOSTICS", "Build with diagnostics")
]
let compute = [Option("COMPUTE_PACK", "Bundled compute helpers"), Option("BVH_BRANCH", "Traversal mode", "2:Previous|3:Standard|4:Experimental")]
let hybrid = [Option("RAYS_PLUS", "Load all replacements")]
let allOptions = quick + display + world + inputOptions + memoryOptions + compute + hybrid

struct Settings: Codable {
    var exe = ""
    var folder = ""
    var profile = ""
    var keepLog = false
    var values: [String: String] = [:]
    var extra: [String: String] = [:]

    static let constrainedMemoryLimit: UInt64 = 16 << 30

    static func isConstrainedMemory(_ physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Bool {
        physicalMemory <= constrainedMemoryLimit
    }

    static let managedKeys: Set<String> = Set(allOptions.map(\.id)).union([
        "WINMAC_METALFX_FG", "WINMAC_FG_MODE", "WINMAC_GAME_DIR", "WINMAC_TITLE_PROFILE", "WINMAC_GPU", "WINMAC_GAME_EXE"])

    static func defaultLabel(for option: Option, physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> String {
        let small = isConstrainedMemory(physicalMemory)
        switch option.id {
        case "WINMAC_CONSOLE": return "Series S (default)"
        case "WINMAC_METAL_ASPECT_16_9": return "Fit 16:9 (default)"
        case "WINMAC_UPSCALER_MODE": return "Balanced (58%)"
        case "WINMAC_OUTPUT": return small ? "1920 × 1080 (default)" : "Game default"
        case "RAYS": return small ? "No rays (default)" : "Automatic"
        case "WINMAC_SET": return small ? "16 GB Mac (default)" : "Off (default)"
        case "WINMAC_FG_MODE": return "MetalFX (default)"
        case "WINMAC_KEYS": return "On (default)"
        case "WINMAC_PREWARM": return "Automatic (default)"
        default: return "Default"
        }
    }

    // The switch could previously be saved as a custom Advanced override.
    mutating func migrateAspectRatio() {
        let key = "WINMAC_METAL_ASPECT_16_9"
        if let old = extra.removeValue(forKey: key), values[key] == nil, old == "0" {
            values[key] = old
        }
    }

    // Old preferences stored the on/off switch in values and MVFG as an Advanced override.
    mutating func migrateLegacySettings() {
        migrateAspectRatio()
        let key = "WINMAC_FG_MODE"
        let legacy = values.removeValue(forKey: "WINMAC_METALFX_FG")
        if let mvfg = extra[key].flatMap(Self.fgMode), ["mvfg2x", "mvfg3x"].contains(mvfg) {
            values[key] = mvfg
            extra.removeValue(forKey: key)
            extra.removeValue(forKey: "WINMAC_METALFX_FG")
        } else if values[key] == nil, let mode = Self.fgChoice(mode: nil, legacy: legacy) {
            values[key] = mode == "off" ? "0" : mode
        }
    }

    // off | metalfx | mvfg2x..mvfg4x, or nil when the text names none of them.
    static func fgMode(_ text: String) -> String? {
        var v = text.lowercased()
        if ["0", "off", "false"].contains(v) { return "off" }
        if ["1", "on", "true", "metalfx"].contains(v) { return "metalfx" }
        if v.hasPrefix("mvfg") { v.removeFirst(4) }
        guard v.count == 2, v.hasSuffix("x"), let n = v.first, ("2"..."4").contains(n) else { return nil }
        return "mvfg\(n)x"
    }

    // The mode wins over the old on/off switch, as mvfg_mode() does in metal-bridge.sh.
    static func fgChoice(mode: String?, legacy: String?) -> String? {
        if let mode, let parsed = fgMode(mode) { return parsed }
        guard let legacy else { return nil }
        return ["", "0", "false", "off"].contains(legacy.lowercased()) ? "off" : "metalfx"
    }

    // An Advanced override beats the saved option, as it does for every other switch.
    var fgSelection: String? {
        Self.fgChoice(mode: extra["WINMAC_FG_MODE"], legacy: extra["WINMAC_METALFX_FG"])
            ?? Self.fgChoice(mode: values["WINMAC_FG_MODE"], legacy: values["WINMAC_METALFX_FG"])
    }

    var fgSupported: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(.init(majorVersion: 26, minorVersion: 0, patchVersion: 0))
            && (values["WINMAC_FIDELITYFX_METALFX"] ?? "temporal") == "temporal"
    }

    // MVFG turns the interpolator's capture on by itself, so WINMAC_METALFX_FG stays 0 beside it, and
    // WINMAC_FG_MODE is cleared for the other modes, the default included, so that neither the process
    // nor a pasted command can pick up a mode from the parent shell.
    var fgEnvironment: [String: String] {
        guard fgSupported else { return [:] }
        let mode = fgSelection ?? "metalfx"
        if mode.hasPrefix("mvfg") { return ["WINMAC_FG_MODE": mode, "WINMAC_METALFX_FG": "0"] }
        return ["WINMAC_FG_MODE": "", "WINMAC_METALFX_FG": mode == "off" ? "0" : "1"]
    }

    static func validCustomKey(_ name: String) -> Bool {
        name.range(of: #"^WINMAC_[A-Z0-9_]+$"#, options: .regularExpression) != nil && !name.contains("\n")
    }

    func supportsOutput(_ size: String, physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Bool {
        (!Self.isConstrainedMemory(physicalMemory) && values["WINMAC_CONSOLE"] == "series-x")
            || !["2560x1440", "3840x2160"].contains(size)
    }

    func allowsChoice(option: Option, value: String, physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Bool {
        switch option.id {
        case "WINMAC_CONSOLE": !Self.isConstrainedMemory(physicalMemory) || value != "series-x"
        case "WINMAC_OUTPUT": supportsOutput(value, physicalMemory: physicalMemory)
        case "RAYS": !Self.isConstrainedMemory(physicalMemory) || value == "0"
        default: true
        }
    }

    var hardwareRays: Bool { values["RAYS"] == "1" }
    var lightingMode: String? { Self.isConstrainedMemory() ? "0" : values["RAYS"] }

    var lightingHint: String {
        switch lightingMode {
        case "0": "Usually fastest overall. Even fill lighting without ray tracing."
        case "1": "Usually the fastest ray tracing on supported Macs. Uses Metal ray queries."
        case "compute": "Slower ray tracing without hardware ray queries. Try 1280 × 720 for better performance."
        case "hybrid": "Experimental. Combines hardware and compute rays and runs both builders."
        default: "Normally uses fill lighting. Choose No rays for speed or Hardware rays for fast ray tracing."
        }
    }

    // Let rays.sh discover the full pack even when a saved override or a parent
    // shell specifies a partial list, an external folder or disabled tracing.
    var ignoredOverrides: [String] {
        hardwareRays ? ["WINMAC_SHADER_REPLACE", "WINMAC_SHADER_REPLACE_DIR", "WINMAC_METAL_RT",
                        "WINMAC_RAY_SKIP", "WINMAC_AMBIENT", "WINMAC_ALPHA_LIGHT"] : []
    }

    var active: [Option] { active(physicalMemory: ProcessInfo.processInfo.physicalMemory) }

    func active(physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> [Option] {
        var options = quick + display + world + inputOptions + memoryOptions
        switch Self.isConstrainedMemory(physicalMemory) ? "0" : values["RAYS"] {
        case "compute": options += compute
        case "hybrid": options += hybrid
        default: break
        }
        if !fgSupported { options.removeAll { $0.id == "WINMAC_FG_MODE" || $0.id.hasPrefix("WINMAC_METALFX_FG") } }
        // metal-bridge.sh: (fg_clean() && !mvfg_mode()), and the interpolator is off for Off.
        if fgSelection.map({ $0 == "off" || $0.hasPrefix("mvfg") }) == true {
            options.removeAll { $0.id == "WINMAC_METALFX_FG_CLEAN" }
        }
        return options
    }

    var environment: [String: String] { environment(physicalMemory: ProcessInfo.processInfo.physicalMemory) }

    func environment(physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> [String: String] {
        let small = Self.isConstrainedMemory(physicalMemory)
        let keys = Set(active(physicalMemory: physicalMemory).map(\.id))
        let fgKeys: Set<String> = ["WINMAC_FG_MODE", "WINMAC_METALFX_FG"]
        var result = values.filter { keys.contains($0.key) && !fgKeys.contains($0.key) }
        if !profile.isEmpty { result["WINMAC_TITLE_PROFILE"] = profile }
        if !folder.isEmpty { result["WINMAC_GAME_DIR"] = "Z:" + folder.replacingOccurrences(of: "/", with: "\\") }
        if keepLog { result["WINMAC_METAL_HITCH_MS"] = "100" }
        result.merge(extra.filter { !fgKeys.contains($0.key) && ($0.key == "WINEMSYNC" || Self.validCustomKey($0.key)) }) { _, new in new }
        result.merge(fgEnvironment) { _, new in new }
        result["WINMAC_GPU"] = "metal"
        if small {
            // Series X and the larger outputs do not fit; the 16 GB preset is on unless it is switched off.
            result["WINMAC_CONSOLE"] = "series-s"
            result["WINMAC_SET"] = result["WINMAC_SET"] ?? "16gb"
            result["RAYS"] = "0"
            result["WINMAC_UPSCALER_MODE"] = result["WINMAC_UPSCALER_MODE"] ?? "balanced"
            if !(result["WINMAC_OUTPUT"].map { supportsOutput($0, physicalMemory: physicalMemory) } ?? false) {
                result["WINMAC_OUTPUT"] = "1920x1080"
            }
        }
        if !small && hardwareRays {
            result["RAYS_PLUS"] = "1"
            for key in ignoredOverrides { result.removeValue(forKey: key) }
        }
        return result
    }

    var arguments: [String] { ["tools/macos/repro-native.sh", exe] }

    var command: String { command(physicalMemory: ProcessInfo.processInfo.physicalMemory) }

    func command(physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> String {
        func quote(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        let unset = ignoredOverrides.isEmpty ? [] : ["env"] + ignoredOverrides.flatMap { ["-u", $0] }
        return (unset + environment(physicalMemory: physicalMemory).sorted { $0.key < $1.key }.map { $0.key + "=" + quote($0.value) }
            + arguments.map(quote)).joined(separator: " ")
    }

    func problem(root: URL) -> String? {
        let fm = FileManager.default
        let base = root.resolvingSymlinksInPath().path.lowercased()
        for file in [exe, folder, profile] where !file.isEmpty {
            let path = URL(fileURLWithPath: file).resolvingSymlinksInPath().path.lowercased()
            if path == base || path.hasPrefix(base + "/") { return "Keep game files and profiles outside the WinMac folder." }
            var dir: ObjCBool = false
            if !fm.fileExists(atPath: file, isDirectory: &dir) || !fm.isReadableFile(atPath: file) || dir.boolValue != (file == folder) {
                return "Choose a readable path for \(file)."
            }
        }
        if !fm.isExecutableFile(atPath: root.appendingPathComponent(arguments[0]).path) {
            return "Keep WinMac.app in the main WinMac folder next to setup.sh."
        }
        if exe.isEmpty || !exe.lowercased().hasSuffix(".exe") { return "Choose your game’s .exe file." }
        if folder.isEmpty { return "Choose your game folder." }
        return nil
    }

    func process(root: URL, physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Process {
        let p = Process()
        p.currentDirectoryURL = root
        p.executableURL = root.appendingPathComponent(arguments[0])
        p.arguments = Array(arguments.dropFirst())
        var base = Self.baseEnvironment
        for key in ignoredOverrides { base.removeValue(forKey: key) }
        p.environment = base.merging(environment(physicalMemory: physicalMemory)) { _, new in new }
        return p
    }

    static var baseEnvironment: [String: String] {
        buildBaseEnvironment(from: ProcessInfo.processInfo.environment, home: NSHomeDirectory())
    }

    static func buildBaseEnvironment(from environment: [String: String], home: String) -> [String: String] {
        var env = environment
        let inherited = environment["PATH"].flatMap { $0.isEmpty ? nil : $0 } ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        env["PATH"] = "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:\(home)/.cargo/bin:" + inherited
        return env
    }

    static func setupProcess(root: URL, dmg: URL?) -> Process {
        let p = Process()
        p.currentDirectoryURL = root
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = [root.appendingPathComponent("setup.sh").path]
        var env = baseEnvironment
        env["WINMAC_SKIP_LAUNCHER_BUILD"] = "1"
        env["GPTK_DMG"] = dmg?.path
        p.environment = env
        return p
    }
}
