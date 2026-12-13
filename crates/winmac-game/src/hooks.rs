//! The hooks we place in the title's own code: where each
//! function is, what its first instructions are (the signature a detour
//! checks before it writes, and what it moves), and what the function
//! means to us.

/// A title function to detour.
#[derive(Debug, Clone, Copy)]
pub struct Function {
    /// Its offset in the image.
    pub rva: usize,
    /// Its first whole instructions, five bytes or more: what the detour's
    /// jump displaces. None is a relative branch or a branch's target.
    pub entry: &'static [u8],
    /// Offsets in `entry` of the 32-bit displacements of RIP-relative
    /// operands.
    pub rip_relative: &'static [usize],
}

/// The hooks in the title's code.
#[derive(Debug, Clone, Copy)]
pub struct Hooks {
    /// `xmem_alloc_wc_256_or_break(size) -> address`: a
    /// block of ray-tracing structure memory from the write-combined heap. Its callers: the
    /// structure arena's block, each top level's block, the cube's and the quad's. Detoured
    /// with `bvh_free`, or neither is.
    pub bvh_alloc: Option<Function>,
    /// `xmem_free_bvh(memory)`: gives the memory of a ray-tracing structure back (to the
    /// structure arena when the arena's owns entry says it holds it, else to the
    /// write-combined heap); every caller delays it past the GPU's last use.
    pub bvh_free: Option<Function>,
    /// Offset in the image of `g_mem_bvh_arena_q`: the ray-tracing structure arena, an
    /// allocator object (null before it is made and after the device's end) whose vtable entry
    /// +0x48 takes (this, address) and returns, under a lock of the title's, the size of the
    /// range it handed out there, 0 for an address it did not hand out, and entry +0xC0 (this,
    /// address) whether the address lies in its block (`winmac_gpu::bvh`).
    pub bvh_arena: Option<usize>,
    /// Offset in the image of `g_mem_bvh_alloc_fail_count_q`: two qwords counting the title's
    /// failed allocations of structure memory.
    pub bvh_alloc_fail: Option<usize>,
    /// The title's crowd and traffic density getters, whose answers the density options scale
    /// (`winmac_hle::population`).
    pub population: Option<Population>,
    /// Where the title's start-up stores its world detail distance scale, which the draw
    /// distance option holds (`winmac_hle::population`).
    pub detail_scale: Option<ScaleStore>,
    /// `frame_upscaler_fsr_render_size(fsr, *mut w, *mut h, out_w, out_h) -> i32`:
    /// decides the internal render size fed to the FidelityFX / MetalFX temporal
    /// upscaler (`WINMAC_RENDER_SCALE`, ported from VODKA / larp).
    pub fsr_render_size: Option<Function>,
    /// Exposure spot-meter vignette guards when aiming or moving fast
    /// (`WINMAC_AIM_VIGNETTE=0`, ported from VODKA / Darner / ZiZc3).
    pub aim_vignette: Option<AimVignette>,
}

/// Two byte-verified `jne rel8` guards skipping the aim and high-speed spot-meter
/// vignette blocks when `WINMAC_AIM_VIGNETTE=0` rewrites `0x75` -> `0xeb`.
#[derive(Debug, Clone, Copy)]
pub struct AimVignette {
    pub guards: [(usize, &'static [u8]); 2],
}

impl AimVignette {
    pub const fn jumps(&self) -> [usize; 2] {
        let [(aim, a), (fast, f)] = self.guards;
        [aim + a.len() - 2, fast + f.len() - 2]
    }
}

/// The title's density getters. Each returns a `f32` multiplier in `xmm0`; a detour runs the
/// getter as it was and multiplies its answer. Three are the crowd's (the share of the wanted
/// crowd that is active, the ambient density, the density at set places) and two the
/// traffic's (on the road, parked). A group is detoured whole or not at all.
#[derive(Debug, Clone, Copy)]
pub struct Population {
    /// The share of the wanted crowd that is active, `0..=1.0`.
    pub crowd_active: Function,
    /// The ambient crowd density (a leaf).
    pub crowd: Function,
    /// The crowd density at set places (a leaf).
    pub crowd_places: Function,
    /// The density of vehicles on the road (a leaf).
    pub traffic: Function,
    /// The density of parked vehicles (a leaf).
    pub traffic_parked: Function,
}

/// Code that stores a `f32` global through a RIP-relative operand: the global is found from
/// the code, where the code is what is written here.
#[derive(Debug, Clone, Copy)]
pub struct ScaleStore {
    /// The code's offset in the image.
    pub rva: usize,
    /// The code, up to the end of the instruction that stores the global.
    pub code: &'static [u8],
    /// Offset in `code` of that instruction's 32-bit displacement, its last four bytes.
    pub displacement: usize,
}

impl ScaleStore {
    /// The global's offset in the image, from `code` as read from the image.
    pub fn global(&self, code: &[u8]) -> Option<usize> {
        let d = code.get(self.displacement..self.displacement + 4)?;
        let d = i32::from_le_bytes([d[0], d[1], d[2], d[3]]) as i64;
        usize::try_from(self.rva as i64 + self.code.len() as i64 + d).ok()
    }
}

const HOOKS: Hooks = Hooks {
    // sub rsp, 28h; mov dl, 1.
    bvh_alloc: Some(Function { rva: 0x56A_BF90, entry: &[0x48, 0x83, 0xEC, 0x28, 0xB2, 0x01], rip_relative: &[] }),
    // A push and the frame's allocation.
    bvh_free: Some(Function { rva: 0xBF_AFB0, entry: &[0x56, 0x48, 0x83, 0xEC, 0x20], rip_relative: &[] }),
    bvh_arena: Some(0x842_0808),
    bvh_alloc_fail: Some(0x840_DB20),
    population: Some(Population {
        // sub rsp, 48h; vmovaps [rsp+30h], xmm7.
        crowd_active: Function {
            rva: 0x4_0580,
            entry: &[0x48, 0x83, 0xEC, 0x48, 0xC5, 0xF8, 0x29, 0x7C, 0x24, 0x30],
            rip_relative: &[],
        },
        // The four leaves each start with vmovss xmm0, [rip+disp32].
        crowd: Function { rva: 0x4ED_4F00, entry: &[0xC5, 0xFA, 0x10, 0x05, 0x78, 0x09, 0xF0, 0x01], rip_relative: &[4] },
        crowd_places: Function { rva: 0xE_9F40, entry: &[0xC5, 0xFA, 0x10, 0x05, 0x3C, 0xB9, 0xCE, 0x06], rip_relative: &[4] },
        traffic: Function { rva: 0x513_F300, entry: &[0xC5, 0xFA, 0x10, 0x05, 0x0C, 0x8A, 0x36, 0x05], rip_relative: &[4] },
        traffic_parked: Function { rva: 0x4F5_66A0, entry: &[0xC5, 0xFA, 0x10, 0x05, 0x78, 0x16, 0x55, 0x05], rip_relative: &[4] },
    }),
    // sub rsp, 28h; vbroadcastss xmm0, [rip+disp32]; vmovups [rip+disp32], xmm0.
    detail_scale: Some(ScaleStore {
        rva: 0x1DF_5040,
        code: &[
            0x48, 0x83, 0xEC, 0x28, 0xC4, 0xE2, 0x79, 0x18, 0x05, 0x8B, 0x1E, 0x1D, 0x04, 0xC5, 0xF8, 0x11, 0x05, 0xAB, 0x91,
            0x36, 0x08,
        ],
        displacement: 17,
    }),
    // push r14, rsi, rdi, rbx.
    fsr_render_size: Some(Function {
        rva: 0x28E_F680,
        entry: &[0x41, 0x56, 0x56, 0x57, 0x53],
        rip_relative: &[],
    }),
    aim_vignette: Some(AimVignette {
        guards: [
            // cmp byte [rip+7700FF6h], 1; jne +27h
            (0x49_6aaf, &[0x80, 0x3d, 0xf6, 0x0f, 0x70, 0x07, 0x01, 0x75, 0x27]),
            // test al, 40h; sete cl; or cl, bl; test cl, 1; jne +43h
            (0x49_6b47, &[0xa8, 0x40, 0x0f, 0x94, 0xc1, 0x08, 0xd9, 0xf6, 0xc1, 0x01, 0x75, 0x43]),
        ],
    }),
};

/// Parses `WINMAC_RENDER_SCALE` (`performance`, `balanced`, `quality`, or a
/// factor in `0.50..=1.0`, or percentage like `55%`). On Series S, scales above
/// the stock `2/3` are capped to `2/3` unless `uncap` (`WINMAC_RENDER_SCALE_UNCAP=1`)
/// is set; callers still clamp render area to the Series S stock pixel budget.
/// Returns `None` when unset/off.
pub fn parse_render_scale(value: Option<&str>, series_s: bool) -> Option<f32> {
    parse_render_scale_opt(value, series_s, false)
}

pub fn parse_render_scale_opt(value: Option<&str>, series_s: bool, uncap: bool) -> Option<f32> {
    let raw = value?.trim();
    if raw.is_empty() || raw == "0" || raw.eq_ignore_ascii_case("off") || raw.eq_ignore_ascii_case("default") {
        return None;
    }
    let scale = match raw.to_ascii_lowercase().as_str() {
        "performance" | "perf" => 0.50_f32,
        "balanced" => 0.58_f32,
        "quality" => 2.0_f32 / 3.0_f32,
        "native" => 1.0_f32,
        s => {
            if let Some(pct) = s.strip_suffix('%') {
                pct.trim().parse::<f32>().ok()? / 100.0
            } else {
                s.parse::<f32>().ok()?
            }
        }
    };
    if !scale.is_finite() || scale <= 0.0 {
        return None;
    }
    let max_scale = if series_s && !uncap { 2.0_f32 / 3.0_f32 } else { 1.0_f32 };
    Some(scale.clamp(0.50, max_scale))
}

/// Stock Series S internal render pixel budget (`1707x960` at 1440p × 2/3):
/// uncapped `WINMAC_RENDER_SCALE` on Series S never exceeds this area.
pub const SERIES_S_MAX_RENDER_PIXELS: i64 = 1707 * 960;

/// Computes a 16-pixel-tile-aligned internal render resolution from `(out_w, out_h)`
/// and `scale`, matching the title's spatial filter / sixteenth-size tile grid.
/// When `max_pixels > 0`, shrinks `scale` proportionally if needed to stay under budget.
pub fn scaled_render_size_capped(out_w: i32, out_h: i32, scale: f32, max_pixels: i64) -> (i32, i32) {
    let mut eff = scale;
    if max_pixels > 0 && out_w > 0 && out_h > 0 {
        let target_px = f64::from(out_w) * f64::from(out_h) * f64::from(scale) * f64::from(scale);
        if target_px > max_pixels as f64 {
            eff = ((max_pixels as f64 / (f64::from(out_w) * f64::from(out_h))).sqrt() as f32).min(scale);
        }
    }
    scaled_render_size(out_w, out_h, eff)
}

/// Computes a 16-pixel-tile-aligned internal render resolution from `(out_w, out_h)`
/// and `scale`, matching the title's spatial filter / sixteenth-size tile grid.
pub fn scaled_render_size(out_w: i32, out_h: i32, scale: f32) -> (i32, i32) {
    const GRID: i32 = 16;
    if out_w <= 0 || out_h <= 0 || !scale.is_finite() || scale <= 0.0 {
        return (out_w, out_h);
    }
    let side = |out: i32, min_px: i32| {
        if out <= GRID {
            return out.max(1);
        }
        let max_tiles = (out / GRID).max(1);
        let min_tiles = (min_px / GRID).min(max_tiles).max(1);
        let tiles = ((f64::from(out) * f64::from(scale)) / f64::from(GRID)).round() as i32;
        tiles.clamp(min_tiles, max_tiles) * GRID
    };
    (side(out_w, 320), side(out_h, 192))
}

/// The hooks. Each function's first instructions are compared before a detour is written, so they are
/// placed only where the executable matches them.
pub fn hooks() -> &'static Hooks {
    &HOOKS
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_density_getters_can_be_detoured() {
        let p = hooks().population.expect("the density getters");
        assert!(p.crowd_active.rip_relative.is_empty());
        for f in [p.crowd, p.crowd_places, p.traffic, p.traffic_parked] {
            // vmovss xmm0, [rip+disp32].
            assert_eq!(f.entry[..4], [0xC5, 0xFA, 0x10, 0x05]);
            assert_eq!(f.rip_relative, [4]);
        }
        for f in [p.crowd_active, p.crowd, p.crowd_places, p.traffic, p.traffic_parked] {
            assert!(f.entry.len() >= 5, "a detour's jump needs five bytes");
            assert!(f.rip_relative.iter().all(|&at| at + 4 <= f.entry.len()));
        }
    }

    #[test]
    fn the_detail_scale_is_found_from_the_store() {
        let s = hooks().detail_scale.expect("the store");
        assert_eq!(s.displacement + 4, s.code.len(), "the store ends the code");
        // vmovups [rip+disp32], xmm0.
        assert_eq!(s.code[s.displacement - 4..s.displacement], [0xC5, 0xF8, 0x11, 0x05]);
        let at = s.global(s.code).expect("in the image");
        assert!(at > s.rva + s.code.len() && at % 4 == 0);
        assert_eq!(s.global(&s.code[..s.code.len() - 1]), None);
    }

    #[test]
    fn the_structure_memorys_hooks_can_be_detoured() {
        let hooks = hooks();
        let (alloc, free) = (hooks.bvh_alloc.expect("the structure memory's alloc"), hooks.bvh_free.expect("and free"));
        assert!(hooks.bvh_arena.is_some());
        for f in [alloc, free] {
            assert!(f.entry.len() >= 5, "a detour's jump needs five bytes");
            assert!(f.rip_relative.iter().all(|&at| at + 4 <= f.entry.len()));
        }
    }

    #[test]
    fn render_scale_hook_and_tile_rounding() {
        let f = hooks().fsr_render_size.expect("fsr_render_size hook");
        assert!(f.entry.len() >= 5);
        assert!(f.rip_relative.is_empty());

        assert_eq!(parse_render_scale(None, true), None);
        assert_eq!(parse_render_scale(Some("0"), true), None);
        assert_eq!(parse_render_scale(Some("off"), true), None);
        assert_eq!(parse_render_scale(Some("performance"), true), Some(0.50));
        assert_eq!(parse_render_scale(Some("balanced"), true), Some(0.58));
        assert_eq!(parse_render_scale(Some("55%"), true), Some(0.55));
        // Series S caps at 2/3 to avoid render-target heap overflow.
        assert!((parse_render_scale(Some("1.0"), true).unwrap() - (2.0 / 3.0)).abs() < 1e-6);
        assert_eq!(parse_render_scale(Some("1.0"), false), Some(1.0));
        assert_eq!(parse_render_scale(Some("0.2"), true), Some(0.50));

        assert_eq!(scaled_render_size(1280, 720, 0.50), (640, 368));
        assert_eq!(scaled_render_size(1280, 720, 0.55), (704, 400));
        assert_eq!(scaled_render_size(1280, 720, 0.58), (736, 416));
        assert_eq!(scaled_render_size(1280, 720, 2.0 / 3.0), (848, 480));
        assert_eq!(parse_render_scale_opt(Some("0.80"), true, true), Some(0.80));
        assert_eq!(parse_render_scale_opt(Some("1.0"), true, true), Some(1.0));
        assert_eq!(scaled_render_size_capped(1280, 720, 0.80, SERIES_S_MAX_RENDER_PIXELS), (1024, 576));
        assert_eq!(scaled_render_size_capped(1280, 720, 1.00, SERIES_S_MAX_RENDER_PIXELS), (1280, 720));
        let (w4k, h4k) = scaled_render_size_capped(3840, 2160, 1.00, SERIES_S_MAX_RENDER_PIXELS);
        assert!(i64::from(w4k) * i64::from(h4k) <= SERIES_S_MAX_RENDER_PIXELS + 32_768);
    }

    #[test]
    fn aim_vignette_guards_end_in_short_jne() {
        let av = hooks().aim_vignette.expect("aim_vignette guards");
        for (rva, bytes) in av.guards {
            assert!(bytes.len() >= 2);
            assert_eq!(bytes[bytes.len() - 2], 0x75, "guard at {rva:#x} must end in jne rel8");
        }
        assert_eq!(av.jumps(), [0x49_6ab6, 0x49_6b51]);
    }
}
