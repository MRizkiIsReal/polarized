//! Optional post-processing shader strips applied to GFX10 native code before
//! translation (each effect kept unless explicitly disabled).
//!
//! Ported from skuza-oss/vodka (`crates/larp-shader/src/emit/postfx.rs`,
//! GPL-3.0-or-later), originally adapted from Darner (TrustNo1, GPL-3.0),
//! VIda, and ZiZc3.
//!
//! Supported strips (`WINMAC_VIGNETTE=0`, `WINMAC_DARK_EDGES=0`,
//! `WINMAC_DEPTH_OF_FIELD=0`, `WINMAC_HEAT_HAZE=0`):
//! - Vignette: turns the composite vignette weight guard into an unconditional
//!   branch.
//! - Dark edges (screen gradient): rewrites the composite and local-exposure
//!   bilateral grid gradient multiplies into multiplies by 1.0 together so
//!   exposure lookup stays consistent.
//! - Depth of field: replaces circle-of-confusion `v_med3_f32` clamps to 23.0
//!   with zero so pixels remain in focus.
//! - Heat haze: takes the built-in zero-heat-haze skip path in early-composite
//!   and atmospheric scattering shaders while keeping atmospheric in-scattering
//!   intact.
//!
//! Programs are patched only when their decoded GFX10 shape matches exactly;
//! every other shader is left untouched.

use super::Container;
use crate::dxbc::FourCC;
use crate::gfx10::{self, Fields, Operand};
use crate::native::{HwStage, NativeProgram};

/// Which screen effects a translation leaves out.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Strips {
    pub vignette: bool,
    pub gradient: bool,
    pub dof: bool,
    pub heat_haze: bool,
}

impl Strips {
    pub fn any(self) -> bool {
        self != Strips::default()
    }
}

thread_local! {
    /// What this thread's translations leave out.
    static STRIPS: std::cell::Cell<Strips> = const {
        std::cell::Cell::new(Strips {
            vignette: false,
            gradient: false,
            dof: false,
            heat_haze: false,
        })
    };
}

/// `s_cbranch_scc1 +83` and the `s_branch +83` that replaces it.
const GUARD: u32 = 0xbf85_0053;
const ALWAYS: u32 = 0xbf82_0053;

/// Runs `f` with `strips` left out of what it translates. The previous strips
/// are restored when `f` returns or unwinds.
pub fn with_postfx_strips<R>(strips: Strips, f: impl FnOnce() -> R) -> R {
    struct Restore(Strips);
    impl Drop for Restore {
        fn drop(&mut self) {
            STRIPS.set(self.0);
        }
    }
    let _restore = Restore(STRIPS.replace(strips));
    f()
}

/// The vignette guard (`PS_Composite*` and `PS_LateComposite` share an inline
/// `ApplyVignette` block behind one constant): `s_buffer_load_dwordx4 s[d:d+3], _, 544` ;
/// `s_waitcnt` ; `s_cmp_eq_u32 s[d+3], 0` ; `s_cbranch_scc1 +83`.
fn vignette_branch(native: &NativeProgram) -> Option<(usize, u32)> {
    if native.stage != HwStage::Ps {
        return None;
    }
    let insns = gfx10::decode(&native.code).ok()?;
    insns.windows(4).find_map(|w| {
        let [load, wait, cmp, branch] = w else {
            return None;
        };
        if load.name() != Some("s_buffer_load_dwordx4")
            || wait.name() != Some("s_waitcnt")
            || cmp.name() != Some("s_cmp_eq_u32")
            || branch.name() != Some("s_cbranch_scc1")
            || branch.words.first().copied() != Some(GUARD)
        {
            return None;
        }
        let Fields::Smem {
            data: Some(Operand::Scalar { code: d, dwords: 4 }),
            offset: 544,
            ..
        } = load.fields(native.wave64)
        else {
            return None;
        };
        let Fields::Sop { src, .. } = cmp.fields(native.wave64) else {
            return None;
        };
        let weight = [
            Operand::Scalar {
                code: d.saturating_add(3),
                dwords: 1,
            },
            Operand::Const(128),
        ];
        (src.as_slice() == weight).then_some((branch.offset, ALWAYS))
    })
}

/// The PostFX composite screen gradient (`WINMAC_DARK_EDGES=0`): finds the six
/// `v_mul_legacy_f32` instructions multiplying the scene colour by the vertical
/// (`0x290`, lerped on `v5`) and horizontal (`0x2d0`, lerped on `v4`) gradients
/// and turns them into multiplies by inline `1.0`.
fn find_postfx_gradient_muls(native: &NativeProgram) -> Option<[(usize, u32); 6]> {
    if native.stage != HwStage::Ps {
        return None;
    }
    let insns = gfx10::decode(&native.code).ok()?;
    let load16 = |i: &gfx10::Instruction, at: i32| {
        i.name() == Some("s_buffer_load_dwordx16")
            && matches!(
                i.fields(native.wave64),
                Fields::Smem {
                    data: Some(Operand::Scalar { dwords: 16, .. }),
                    offset,
                    ..
                } if offset == at
            )
    };
    let start = insns.iter().position(|i| load16(i, 0x290))?;
    let horizontal = start + insns[start..].iter().position(|i| load16(i, 0x2d0))?;
    let end = horizontal
        + insns[horizontal..]
            .iter()
            .position(|i| i.name() == Some("s_cbranch_scc1"))?;
    let last_writer = |k: usize, r: u32| (start..k).rev().find(|&j| writes_vgpr(&insns[j], r));
    let lerp_on = |k: usize, r: u32, uv: u32| {
        last_writer(k, r).is_some_and(
            |j| matches!(insns[j].words.as_slice(), &[w] if w >> 25 == 0x2b && (w >> 9) & 0xff == uv),
        )
    };
    // (vdst, vsrc1, src0 as a VGPR) of a one-word VOP2 v_mul_legacy_f32.
    let mul = |i: &gfx10::Instruction| -> Option<(u32, u32, u32)> {
        let &[w] = i.words.as_slice() else {
            return None;
        };
        let src0 = w & 0x1ff;
        (i.name() == Some("v_mul_legacy_f32") && w >> 25 == 0x07 && src0 >= 256)
            .then(|| ((w >> 17) & 0xff, (w >> 9) & 0xff, src0 - 256))
    };
    let mut firsts: Vec<(usize, u32, u32)> = Vec::new();
    let mut seconds: Vec<(usize, u32, u32, usize)> = Vec::new();
    for k in horizontal..end {
        let Some((d, s1, s0)) = mul(&insns[k]) else {
            continue;
        };
        let pair = [(s0, s1), (s1, s0)];
        if let Some(&(_, c)) = pair
            .iter()
            .find(|&&(g, c)| lerp_on(k, g, 5) && !lerp_on(k, c, 5))
        {
            firsts.push((k, d, c));
        } else if let Some((a, j)) = pair.iter().find_map(|&(a, h)| {
            let j = last_writer(k, a)?;
            (lerp_on(k, h, 4) && firsts.iter().any(|f| f.0 == j)).then_some((a, j))
        }) {
            seconds.push((k, d, a, j));
        }
    }
    if firsts.len() != 3 || seconds.len() != 3 {
        return None;
    }
    let mut paired: Vec<usize> = seconds.iter().map(|s| s.3).collect();
    paired.sort_unstable();
    paired.dedup();
    if paired.len() != 3 {
        return None;
    }
    const ONE: u32 = 0xf2; // inline constant 1.0
    let op = |vdst: u32, vsrc1: u32| 0x0e00_0000 | (vdst << 17) | (vsrc1 << 9) | ONE;
    let mut out = [(0, 0); 6];
    for (n, (k, d, src)) in firsts
        .iter()
        .copied()
        .chain(seconds.iter().map(|&(k, d, a, _)| (k, d, a)))
        .enumerate()
    {
        out[n] = (insns[k].offset, op(d, src));
    }
    Some(out)
}

/// The local-exposure bilateral grid's copy of the screen gradient so exposure
/// lookup stays matched when `WINMAC_DARK_EDGES=0` removes the composite gradient.
fn find_grid_gradient_muls(native: &NativeProgram) -> Option<[(usize, u32); 6]> {
    if native.stage != HwStage::Cs {
        return None;
    }
    let insns = gfx10::decode(&native.code).ok()?;
    let last_writer = |k: usize, r: u32| (0..k).rev().find(|&j| writes_vgpr(&insns[j], r));
    let lerp_on = |k: usize, r: u32| {
        last_writer(k, r).and_then(|j| match insns[j].words.as_slice() {
            &[w] if w >> 25 == 0x2b => Some((w >> 9) & 0xff),
            _ => None,
        })
    };
    let sampled = |k: usize, r: u32| {
        last_writer(k, r)
            .is_some_and(|j| insns[j].words.first().is_some_and(|w| w >> 26 == 0x3c))
    };
    let mul = |i: &gfx10::Instruction| -> Option<(u32, u32, u32)> {
        let &[w] = i.words.as_slice() else {
            return None;
        };
        let src0 = w & 0x1ff;
        (i.name() == Some("v_mul_legacy_f32") && w >> 25 == 0x07 && src0 >= 256)
            .then(|| ((w >> 17) & 0xff, (w >> 9) & 0xff, src0 - 256))
    };
    let mut firsts: Vec<(usize, u32, u32, u32)> = Vec::new();
    let mut seconds: Vec<(usize, u32, u32, usize, u32)> = Vec::new();
    for k in 0..insns.len() {
        let Some((d, s1, s0)) = mul(&insns[k]) else {
            continue;
        };
        let pair = [(s0, s1), (s1, s0)];
        if let Some((c, x)) = pair
            .iter()
            .find_map(|&(g, c)| Some((c, lerp_on(k, g).filter(|_| sampled(k, c))?)))
        {
            firsts.push((k, d, c, x));
        } else if let Some((a, j, y)) = pair.iter().find_map(|&(a, h)| {
            let j = last_writer(k, a)?;
            firsts.iter().any(|f| f.0 == j).then_some(())?;
            Some((a, j, lerp_on(k, h)?))
        }) {
            seconds.push((k, d, a, j, y));
        }
    }
    if firsts.len() != 3 || seconds.len() != 3 {
        return None;
    }
    let (x, y) = (firsts[0].3, seconds[0].4);
    if x == y || firsts.iter().any(|f| f.3 != x) || seconds.iter().any(|s| s.4 != y) {
        return None;
    }
    let mut paired: Vec<usize> = seconds.iter().map(|s| s.3).collect();
    paired.sort_unstable();
    paired.dedup();
    if paired.len() != 3 {
        return None;
    }
    const ONE: u32 = 0xf2; // inline constant 1.0
    let op = |vdst: u32, vsrc1: u32| 0x0e00_0000 | (vdst << 17) | (vsrc1 << 9) | ONE;
    let mut out = [(0, 0); 6];
    for (n, (k, d, src)) in firsts
        .iter()
        .map(|&(k, d, c, _)| (k, d, c))
        .chain(seconds.iter().map(|&(k, d, a, _, _)| (k, d, a)))
        .enumerate()
    {
        out[n] = (insns[k].offset, op(d, src));
    }
    Some(out)
}

/// Whether `i` may write VGPR `r` (conservative for multi-register memory loads).
fn writes_vgpr(i: &gfx10::Instruction, r: u32) -> bool {
    let Some(&w) = i.words.first() else {
        return false;
    };
    let w1 = i.words.get(1).copied().unwrap_or(0);
    let span = |base: u32, n: u32| (base..base + n).contains(&r);
    if w >> 31 == 0 {
        return match w >> 25 {
            0x3e => false,
            0x3f => (w >> 9) & 0xff != 2 && (w >> 17) & 0xff == r,
            _ => (w >> 17) & 0xff == r,
        };
    }
    match w >> 26 {
        0x35 => (w >> 16) & 0x3ff >= 0x100 && w & 0xff == r, // VOP3
        0x33 => w & 0xff == r,                               // VOP3P
        0x32 => (w >> 18) & 0xff == r,                       // VINTRP
        0x3c => span((w1 >> 8) & 0xff, ((w >> 8) & 0xf).count_ones().max(1)), // MIMG
        0x38 => span((w1 >> 8) & 0xff, 4),                   // MUBUF / MTBUF
        0x36 | 0x37 => span(w1 >> 24, 4),                    // DS, FLAT / GLOBAL
        _ => false,
    }
}

fn gradient_muls(native: &NativeProgram) -> Option<[(usize, u32); 6]> {
    find_postfx_gradient_muls(native).or_else(|| find_grid_gradient_muls(native))
}

/// Depth of field (`WINMAC_DEPTH_OF_FIELD=0`): rewrites circle-of-confusion
/// `v_med3_f32 coc, x, (-23.0|0), 23.0` clamps into `v_mov_b32 coc, 0` + two `s_nop`.
fn dof_clamps(native: &NativeProgram) -> Vec<(usize, u32)> {
    const MAX: u32 = 0x41b8_0000; // 23.0
    const MIN: u32 = 0xc1b8_0000; // -23.0
    const LITERAL: u32 = 0xff;
    const ZERO: u32 = 0x80; // inline constant 0
    const NOP: u32 = 0xbf80_0000;
    if !matches!(native.stage, HwStage::Ps | HwStage::Cs) {
        return Vec::new();
    }
    let Ok(insns) = gfx10::decode(&native.code) else {
        return Vec::new();
    };
    let mut lows: Vec<u32> = Vec::new();
    let mut out = Vec::new();
    for i in &insns {
        match *i.words.as_slice() {
            // s_mov_b32 s<d>, -23.0
            [w, MIN] if w & 0xff80_ffff == 0xbe80_03ff => lows.push((w >> 16) & 0x7f),
            // v_med3_f32, no abs, clamp or output modifiers
            [w0, w1, MAX] if w0 >> 8 == 0x00d5_5700 && w1 >> 27 == 0 => {
                let (low, high) = ((w1 >> 9) & 0x1ff, (w1 >> 18) & 0x1ff);
                if high == LITERAL && (low == ZERO || lows.contains(&low)) {
                    let mov = 0x7e00_0200 | ((w0 & 0xff) << 17) | ZERO;
                    out.extend([(i.offset, mov), (i.offset + 4, NOP), (i.offset + 8, NOP)]);
                }
            }
            _ => {}
        }
    }
    out
}

/// Heat haze (`WINMAC_HEAT_HAZE=0`) in `PS_EarlyComposite_HeatHaze_*`: takes the
/// built-in zero-heat-haze skip path (`s_cbranch_vccnz` -> `s_branch`).
fn early_composite_heat_haze_branch(native: &NativeProgram) -> Option<(usize, u32)> {
    if native.stage != HwStage::Ps {
        return None;
    }
    let insns = gfx10::decode(&native.code).ok()?;
    insns.windows(11).find_map(|w| {
        let [load, wait, or, cmp, csel, mov_f, vcmp, mov_y, mov_x, andn2, branch] = w else {
            return None;
        };
        if load.name() != Some("s_buffer_load_dwordx2")
            || wait.name() != Some("s_waitcnt")
            || or.name() != Some("s_or_b32")
            || cmp.name() != Some("s_cmp_lg_u32")
            || csel.name() != Some("s_cselect_b32")
            || mov_f.name() != Some("v_mov_b32")
            || vcmp.name() != Some("v_cmp_eq_u32")
            || mov_y.name() != Some("v_mov_b32")
            || mov_x.name() != Some("v_mov_b32")
            || andn2.name() != Some("s_andn2_b64")
            || branch.name() != Some("s_cbranch_vccnz")
        {
            return None;
        }
        let Fields::Smem {
            data: Some(Operand::Scalar { dwords: 2, .. }),
            offset: 0x118,
            ..
        } = load.fields(native.wave64)
        else {
            return None;
        };
        let &[word] = branch.words.as_slice() else {
            return None;
        };
        let rel = word & 0xffff;
        if word >> 16 != 0xbf87 || rel == 0 || rel >= 0x8000 {
            return None;
        }
        Some((branch.offset, 0xbf82_0000 | rel))
    })
}

/// Heat haze (`WINMAC_HEAT_HAZE=0`) in `CS_*ApplyDiffusionInScattering_HeatHaze`:
/// forces active lanes into the built-in zero-haze `if` path while keeping
/// atmospheric in-scattering intact.
fn scattering_heat_haze_guard(native: &NativeProgram) -> Option<(usize, u32)> {
    const THRESHOLD: u32 = 0x3727_c5ac; // 1e-5f heat-haze amplitude threshold
    const NOP: u32 = 0xbf80_0000;
    if native.stage != HwStage::Cs {
        return None;
    }
    let insns = gfx10::decode(&native.code).ok()?;
    let has_threshold = insns.iter().any(|i| {
        i.name() == Some("v_cmpx_lt_f32") && matches!(i.words.as_slice(), [_, THRESHOLD])
    });
    if !has_threshold {
        return None;
    }
    insns.windows(6).find_map(|w| {
        let [guard, skip_if, zero, wait, flip, skip_else] = w else {
            return None;
        };
        if skip_if.name() != Some("s_cbranch_execz")
            || skip_if.words.first().copied() != Some(0xbf88_0002)
            || zero.name() != Some("v_mov_b32")
            || !matches!(zero.words.as_slice(), &[z] if z & 0xfe01_ffff == 0x7e00_0280)
            || wait.name() != Some("s_waitcnt")
            || flip.name() != Some("s_andn2_b64")
            || skip_else.name() != Some("s_cbranch_execz")
        {
            return None;
        }
        let &[else_w] = skip_else.words.as_slice() else {
            return None;
        };
        let rel = else_w & 0xffff;
        if else_w >> 16 != 0xbf88 || rel < 0x100 || rel >= 0x8000 {
            return None;
        }
        let &[gw] = guard.words.as_slice() else {
            return None;
        };
        if guard.name() == Some("s_and_saveexec_b64") && gw & 0xff80_ffff == 0xbe80_246a {
            let sdst = (gw >> 16) & 0x7f;
            return Some((guard.offset, 0xbe80_047e | (sdst << 16)));
        }
        if guard.name() == Some("v_cmpx_eq_u32") && gw & 0xfffe_00ff == 0x7da4_0080 {
            return Some((guard.offset, NOP));
        }
        None
    })
}

fn heat_haze_patch(native: &NativeProgram) -> Option<(usize, u32)> {
    early_composite_heat_haze_branch(native).or_else(|| scattering_heat_haze_guard(native))
}

fn patches(native: &NativeProgram, strips: Strips) -> Vec<(usize, u32)> {
    let mut out = Vec::new();
    if !strips.any() {
        return out;
    }
    if strips.vignette {
        out.extend(vignette_branch(native));
    }
    if strips.gradient {
        out.extend(gradient_muls(native).into_iter().flatten());
    }
    if strips.dof {
        out.extend(dof_clamps(native));
    }
    if strips.heat_haze {
        out.extend(heat_haze_patch(native));
    }
    out
}

/// Patches `native` with what [`with_postfx_strips`] requests.
pub(super) fn apply(native: &mut NativeProgram) {
    let found = patches(native, STRIPS.get());
    for &(at, word) in &found {
        native.code[at..at + 4].copy_from_slice(&word.to_le_bytes());
    }
}

/// Returns which of `asked` actually modify the program inside `container`.
/// Uses cheap byte substring checks before decoding so unrelated shaders incur
/// negligible overhead and keep their normal cache keys.
pub fn postfx_strips_for(container: &[u8], asked: Strips) -> Strips {
    const GRID: &[u8] = b"ComputeLuminanceBilateralGrid";
    let none = Strips::default();
    if !asked.any() {
        return none;
    }
    let composite = container.len() <= 16_384 && container.windows(9).any(|w| w == b"Composite");
    let grid = asked.gradient
        && container.len() <= 65_536
        && container.windows(GRID.len()).any(|w| w == GRID);
    const DOF: [&[u8]; 5] = [
        b"CoC",
        b"DOF",
        b"Composite",
        b"TileDownsample",
        b"Downsample8x8",
    ];
    let dof = asked.dof
        && container.len() <= 16_384
        && DOF
            .iter()
            .any(|n| container.windows(n.len()).any(|w| w == *n));
    let heat_haze = asked.heat_haze
        && container.len() <= 16_384
        && container.windows(8).any(|w| w == b"HeatHaze");
    if !composite && !grid && !dof && !heat_haze {
        return none;
    }
    let Ok(c) = Container::parse(container) else {
        return none;
    };
    let Some(dxil) = c.part(FourCC::DXIL).or_else(|| c.part(FourCC::ACCC)) else {
        return none;
    };
    let Ok(programs) = crate::native_programs(dxil.data) else {
        return none;
    };
    let has = |find: &dyn Fn(&NativeProgram) -> bool| programs.iter().any(find);
    Strips {
        vignette: asked.vignette && composite && has(&|p| vignette_branch(p).is_some()),
        gradient: asked.gradient
            && has(&|p| {
                composite && find_postfx_gradient_muls(p).is_some()
                    || grid && find_grid_gradient_muls(p).is_some()
            }),
        dof: dof && has(&|p| !dof_clamps(p).is_empty()),
        heat_haze: heat_haze && has(&|p| heat_haze_patch(p).is_some()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const ENDPGM: u32 = 0xbf81_0000;
    const NOP: u32 = 0xbf80_0000;
    const WAIT: u32 = 0xbf8c_0000;
    const SCC1: u32 = 0xbf85_0000;
    const VIGNETTE: Strips = Strips {
        vignette: true,
        gradient: false,
        dof: false,
        heat_haze: false,
    };
    const GRADIENT: Strips = Strips {
        vignette: false,
        gradient: true,
        dof: false,
        heat_haze: false,
    };
    const DOF: Strips = Strips {
        vignette: false,
        gradient: false,
        dof: true,
        heat_haze: false,
    };
    const HEAT_HAZE: Strips = Strips {
        vignette: false,
        gradient: false,
        dof: false,
        heat_haze: true,
    };
    const ALL: Strips = Strips {
        vignette: true,
        gradient: true,
        dof: true,
        heat_haze: true,
    };

    fn program(stage: HwStage, words: &[u32]) -> NativeProgram {
        NativeProgram {
            stage,
            wave64: true,
            vgprs: 64,
            layout: Vec::new(),
            used: Vec::new(),
            io: Default::default(),
            code: words.iter().flat_map(|w| w.to_le_bytes()).collect(),
        }
    }

    fn load(op: u32, sdata: u32, offset: u32) -> [u32; 2] {
        [0xf400_0000 | op << 18 | sdata << 6, 0xfa00_0000 | offset]
    }

    fn guarded(offset: u32, skip: u32) -> NativeProgram {
        let mut words = load(10, 8, offset).to_vec();
        words.extend([WAIT, 0xbf06_800b, SCC1 | skip]);
        words.resize(words.len() + skip as usize, NOP);
        words.push(ENDPGM);
        program(HwStage::Ps, &words)
    }

    fn vop2(op: u32, vdst: u32, src0: u32, vsrc1: u32) -> u32 {
        op << 25 | vdst << 17 | vsrc1 << 9 | (256 + src0)
    }

    fn clamps() -> NativeProgram {
        #[rustfmt::skip]
        let words = [
            0xbe88_03ff, 0xc1b8_0000,
            0xd557_0001, 0x03fc_1102, 0x41b8_0000,
            0xd557_0007, 0x03fd_0107, 0x41b8_0000,
            0xd557_0002, 0x03fc_1302, 0x41b8_0000,
            ENDPGM,
        ];
        program(HwStage::Ps, &words)
    }

    fn composite() -> NativeProgram {
        let mut words = load(12, 16, 0x290).to_vec();
        words.extend(load(12, 32, 0x2d0));
        words.push(WAIT);
        for c in 0..3 {
            words.push(vop2(43, 10 + c, 20, 5));
            words.push(vop2(43, 13 + c, 21, 4));
        }
        for c in 0..3 {
            words.push(vop2(7, 30 + c, 10 + c, c));
            words.push(vop2(7, 33 + c, 30 + c, 13 + c));
        }
        words.extend([SCC1, ENDPGM]);
        program(HwStage::Ps, &words)
    }

    fn grid() -> NativeProgram {
        let mut words = vec![0xf080_0708, 0x0000_0008, WAIT];
        for c in 0..3 {
            words.push(vop2(43, 10 + c, 20, 40));
            words.push(vop2(43, 13 + c, 21, 41));
        }
        for c in 0..3 {
            words.push(vop2(7, 30 + c, 10 + c, c));
            words.push(vop2(7, 33 + c, 30 + c, 13 + c));
        }
        words.push(ENDPGM);
        program(HwStage::Cs, &words)
    }

    fn names(p: &NativeProgram, at: &[(usize, u32)]) -> Vec<&'static str> {
        let insns = gfx10::decode(&p.code).unwrap();
        at.iter()
            .map(|&(a, _)| {
                insns
                    .iter()
                    .find(|i| i.offset == a)
                    .unwrap()
                    .name()
                    .unwrap()
            })
            .collect()
    }

    #[test]
    fn dof_clamps_become_zero() {
        let mut p = clamps();
        let found = patches(&p, DOF);
        assert_eq!(
            found,
            [
                (8, 0x7e02_0280),
                (12, NOP),
                (16, NOP),
                (20, 0x7e0e_0280),
                (24, NOP),
                (28, NOP)
            ]
        );
        assert!(patches(&p, VIGNETTE).is_empty());
        with_postfx_strips(DOF, || apply(&mut p));
        assert_eq!(names(&p, &[found[0], found[3]]), ["v_mov_b32"; 2]);
    }

    #[test]
    fn vignette_guard_becomes_branch_only_when_asked() {
        let mut p = guarded(544, 83);
        let original = p.code.clone();
        apply(&mut p);
        with_postfx_strips(GRADIENT, || apply(&mut p));
        with_postfx_strips(DOF, || apply(&mut p));
        assert_eq!(p.code, original);
        with_postfx_strips(VIGNETTE, || apply(&mut p));
        assert_eq!(p.code[16..20], ALWAYS.to_le_bytes());
        assert_eq!(gfx10::decode(&p.code).unwrap()[3].name(), Some("s_branch"));
        assert!(patches(&guarded(540, 83), VIGNETTE).is_empty());
    }

    #[test]
    fn gradient_multiplies_become_multiplies_by_one() {
        for mut p in [composite(), grid()] {
            let found = patches(&p, GRADIENT);
            assert_eq!(found.len(), 6);
            assert!(found.iter().all(|&(_, w)| w & 0x1ff == 0xf2));
            with_postfx_strips(GRADIENT, || apply(&mut p));
            assert_eq!(names(&p, &found), ["v_mul_legacy_f32"; 6]);
        }
    }

    #[test]
    fn strips_restore_on_exit_and_unwind() {
        let mut p = composite();
        with_postfx_strips(ALL, || {
            assert_eq!(STRIPS.get(), ALL);
            apply(&mut p);
        });
        assert_eq!(STRIPS.get(), Strips::default());
        let unwound = std::panic::catch_unwind(|| {
            with_postfx_strips(ALL, || -> usize { panic!("unwind") })
        });
        assert!(unwound.is_err());
        assert_eq!(STRIPS.get(), Strips::default());
    }

    #[test]
    fn heat_haze_guards_skip_only_when_asked() {
        let padded = |stage: HwStage, head: &[u32], skip: usize| {
            let mut words = head.to_vec();
            words.resize(words.len() + skip, NOP);
            words.push(ENDPGM);
            program(stage, &words)
        };

        let mut ps = padded(
            HwStage::Ps,
            &[
                0xf424_0016,
                0xfa00_0118,
                WAIT,
                0x8800_0100,
                0xbf07_8000,
                0x8500_80c1,
                0x7e0a_0200,
                0x7d84_0ac1,
                0x7e0a_0302,
                0x7e0e_0300,
                0x8aea_6a7e,
                0xbf87_012a,
            ],
            0x12a,
        );
        assert!(patches(&ps, Strips { heat_haze: false, ..ALL }).is_empty());
        let found = patches(&ps, HEAT_HAZE);
        assert_eq!(found, [(44, 0xbf82_012a)]);
        with_postfx_strips(HEAT_HAZE, || apply(&mut ps));
        assert_eq!(names(&ps, &found), ["s_branch"]);

        let mut cs_direct = padded(
            HwStage::Cs,
            &[
                0xbeca_246a,
                0xbf88_0002,
                0x7e12_0280,
                0xbf8c_3f70,
                0x8afe_7e4a,
                0xbf88_015e,
                0x7c22_24ff,
                0x3727_c5ac,
            ],
            0x15e,
        );
        let found = patches(&cs_direct, HEAT_HAZE);
        assert_eq!(found, [(0, 0xbeca_047e)]);
        with_postfx_strips(HEAT_HAZE, || apply(&mut cs_direct));
        assert_eq!(names(&cs_direct, &found), ["s_mov_b64"]);

        let mut cs_indirect = padded(
            HwStage::Cs,
            &[
                0x7da4_1080,
                0xbf88_0002,
                0x7e14_0280,
                0xbf8c_3f70,
                0x8afe_7e4a,
                0xbf88_015d,
                0x7c22_26ff,
                0x3727_c5ac,
            ],
            0x15d,
        );
        let found = patches(&cs_indirect, HEAT_HAZE);
        assert_eq!(found, [(0, NOP)]);
        with_postfx_strips(HEAT_HAZE, || apply(&mut cs_indirect));
        assert_eq!(names(&cs_indirect, &found), ["s_nop"]);
    }
}
