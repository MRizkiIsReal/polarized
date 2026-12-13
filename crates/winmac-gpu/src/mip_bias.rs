//! `WINMAC_MIP_BIAS`: opt-in texture LOD bias added to sampler descriptors
//! on Metal (`View::Sampler` and `View::ConsoleSampler`), off by default.
//! Ported from VODKA 0.3.2 (`crates/larp-gpu/src/mip_bias.rs`, `larpcity/larp`
//! `#2018`, GPL-3.0-or-later).
//!
//! - `auto`: `log2(render_w / output_w) - 1.0` while upscaling.
//! - `auto-soft`: `log2(render_w / output_w)` (gentler, avoids distant foliage shimmer).
//! - `<float>` (e.g. `-0.75`): explicit bias offset added to the title's bias.
//!
//! Comparison, min/max reduction, flat-LOD (`min_lod >= max_lod`), and point
//! samplers are kept untouched; static root samplers are left untouched.

use std::sync::atomic::{AtomicBool, AtomicU32, Ordering::Relaxed};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

pub(crate) const SWITCH: &str = "WINMAC_MIP_BIAS";

const SUMMARY_SAMPLERS: u64 = 256;
const SUMMARY_AFTER: Duration = Duration::from_secs(30);
const MAX_OFFSET: f32 = 16.0;
const BIAS_MIN: f32 = -16.0;
const BIAS_MAX: f32 = 15.99;

/// Active `render_w / output_w` ratio as f32 bits (`0` = unknown/off).
static RENDER_RATIO: AtomicU32 = AtomicU32::new(0);
static SUMMARISED: AtomicBool = AtomicBool::new(false);

#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) enum Mode {
    Off,
    Auto,
    AutoSoft,
    Offset(f32),
}

pub(crate) fn parse(value: &str) -> Mode {
    let value = value.trim();
    if value.eq_ignore_ascii_case("auto") {
        return Mode::Auto;
    }
    if value.eq_ignore_ascii_case("auto-soft") {
        return Mode::AutoSoft;
    }
    match value.parse::<f32>() {
        Ok(v) if v.is_finite() => Mode::Offset(v.clamp(-MAX_OFFSET, MAX_OFFSET)),
        _ => Mode::Off,
    }
}

fn mode() -> Mode {
    static MODE: OnceLock<Mode> = OnceLock::new();
    *MODE.get_or_init(|| std::env::var(SWITCH).map_or(Mode::Off, |v| parse(&v)))
}

/// Startup fallback ratio before the first `temporal_upscale` call: if MetalFX
/// upscaling is selected, read `WINMAC_RENDER_SCALE` (or default Series S 2/3)
/// so samplers built during loading still receive the right bias.
fn startup_ratio() -> Option<f32> {
    static FALLBACK: OnceLock<Option<f32>> = OnceLock::new();
    *FALLBACK.get_or_init(|| {
        let mfx = std::env::var("WINMAC_FIDELITYFX_METALFX").ok();
        let active = matches!(mfx.as_deref().map(str::trim), Some("temporal" | "spatial" | "bilinear" | "1"));
        if !active {
            return None;
        }
        let scale = std::env::var("WINMAC_RENDER_SCALE").ok().and_then(|v| {
            let s = v.trim().to_ascii_lowercase();
            match s.as_str() {
                "performance" | "perf" => Some(0.50_f32),
                "balanced" => Some(0.58_f32),
                "quality" => Some(2.0_f32 / 3.0_f32),
                "native" => Some(1.0_f32),
                _ => s
                    .strip_suffix('%')
                    .and_then(|p| p.trim().parse::<f32>().ok().map(|v| v / 100.0))
                    .or_else(|| s.parse::<f32>().ok()),
            }
        });
        let r = scale.filter(|r| r.is_finite() && *r > 0.0 && *r <= 1.0).unwrap_or(2.0_f32 / 3.0_f32);
        Some(r)
    })
}

/// Updates the active render/output width ratio from the upscaler.
#[allow(dead_code)]
pub(crate) fn set_scale(ratio: Option<f32>) {
    let bits = ratio.filter(|r| r.is_finite() && *r > 0.0).map_or(0, f32::to_bits);
    RENDER_RATIO.store(bits, Relaxed);
}

fn render_ratio() -> Option<f32> {
    let bits = RENDER_RATIO.load(Relaxed);
    if bits != 0 {
        return Some(f32::from_bits(bits));
    }
    startup_ratio()
}

pub(crate) fn offset(mode: Mode, ratio: Option<f32>) -> f32 {
    let log = |r: Option<f32>| r.filter(|v| v.is_finite() && *v > 0.0).map(f32::log2);
    let v = match mode {
        Mode::Off => 0.0,
        Mode::Auto => log(ratio).map_or(0.0, |l| l - 1.0),
        Mode::AutoSoft => log(ratio).unwrap_or(0.0),
        Mode::Offset(v) => v,
    };
    if v.is_finite() { v.clamp(-MAX_OFFSET, MAX_OFFSET) } else { 0.0 }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Verdict {
    Changed,
    Same,
    Comparison,
    Reduction,
    FlatLod,
    Point,
}

/// Applies `bias_offset` to D3D12 sampler words (`[filter, u, v, w, bias,
/// max_aniso, compare_func, border_r, g, b, a, min_lod, max_lod]`).
fn apply_words(mut w: [u32; 13], bias_offset: f32) -> ([u32; 13], Verdict) {
    let filter = w[0];
    let reduction = (filter >> 7) & 3;
    let compare_func = w[6];
    let min_lod = f32::from_bits(w[11]);
    let max_lod = f32::from_bits(w[12]);
    let verdict = if reduction == 1 || compare_func > 1 {
        Verdict::Comparison
    } else if reduction != 0 {
        Verdict::Reduction
    } else if min_lod >= max_lod {
        Verdict::FlatLod
    } else if filter & 0x40 == 0 && filter & 0x14 == 0 {
        Verdict::Point
    } else if bias_offset == 0.0 {
        Verdict::Same
    } else {
        let own = f32::from_bits(w[4]);
        let base = if own.is_nan() { 0.0 } else { own };
        let next = (base + bias_offset).clamp(BIAS_MIN, BIAS_MAX);
        if next == own {
            Verdict::Same
        } else {
            w[4] = next.to_bits();
            Verdict::Changed
        }
    };
    (w, verdict)
}

#[derive(Default)]
struct Stats {
    first: Option<Instant>,
    announced: bool,
    summarised: bool,
    total: u64,
    changed: u64,
    same: u64,
    kept: [u64; 4],
}

static STATS: OnceLock<Mutex<Stats>> = OnceLock::new();

/// Adjusts a 13-word D3D12 sampler description according to `WINMAC_MIP_BIAS`.
/// Off (default): returns `words` untouched after one `OnceLock` load.
#[allow(dead_code)]
pub(crate) fn adjust_words(words: [u32; 13]) -> [u32; 13] {
    let m = mode();
    if m == Mode::Off {
        return words;
    }
    let ratio = render_ratio();
    let off = offset(m, ratio);
    let (out, verdict) = apply_words(words, off);
    if SUMMARISED.load(Relaxed) {
        return out;
    }
    let mut s = STATS.get_or_init(Mutex::default).lock().unwrap_or_else(|e| e.into_inner());
    let first = *s.first.get_or_insert_with(Instant::now);
    if !s.announced {
        s.announced = true;
        tracing::info!(
            mode = ?m,
            offset = format_args!("{off:+.3}"),
            ratio = ratio.unwrap_or(0.0),
            "WINMAC_MIP_BIAS active on Metal samplers"
        );
    }
    s.total += 1;
    match verdict {
        Verdict::Changed => s.changed += 1,
        Verdict::Same => s.same += 1,
        Verdict::Comparison => s.kept[0] += 1,
        Verdict::Reduction => s.kept[1] += 1,
        Verdict::FlatLod => s.kept[2] += 1,
        Verdict::Point => s.kept[3] += 1,
    }
    if !s.summarised && (s.total >= SUMMARY_SAMPLERS || first.elapsed() >= SUMMARY_AFTER) {
        s.summarised = true;
        SUMMARISED.store(true, Relaxed);
        tracing::info!(
            total = s.total,
            changed = s.changed,
            same = s.same,
            comparison = s.kept[0],
            reduction = s.kept[1],
            flat_lod = s.kept[2],
            point = s.kept[3],
            "WINMAC_MIP_BIAS sampler summary"
        );
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn linear_sampler(bias: f32) -> [u32; 13] {
        // D3D12_FILTER_MIN_MAG_MIP_LINEAR = 0x15, NEVER = 1, LOD 0..1000.
        [0x15, 1, 1, 1, bias.to_bits(), 1, 1, 0, 0, 0, 0, 0.0f32.to_bits(), 1000.0f32.to_bits()]
    }

    #[test]
    fn parses_modes_and_computes_offsets() {
        assert_eq!(parse(""), Mode::Off);
        assert_eq!(parse("auto"), Mode::Auto);
        assert_eq!(parse("AUTO-SOFT"), Mode::AutoSoft);
        assert_eq!(parse("-0.75"), Mode::Offset(-0.75));
        assert_eq!(parse("NaN"), Mode::Off);
        assert!((offset(Mode::AutoSoft, Some(960.0 / 1280.0)) - (0.75f32).log2()).abs() < 1e-4);
        assert!((offset(Mode::Auto, Some(960.0 / 1280.0)) - ((0.75f32).log2() - 1.0)).abs() < 1e-4);
        assert_eq!(offset(Mode::AutoSoft, None), 0.0);
    }

    #[test]
    fn biases_linear_and_aniso_samplers_while_skipping_comparison_point_and_flat() {
        let (out, v) = apply_words(linear_sampler(-0.25), -0.5);
        assert_eq!(v, Verdict::Changed);
        assert!((f32::from_bits(out[4]) - (-0.75)).abs() < 1e-6);

        let mut cmp = linear_sampler(0.0);
        cmp[6] = 4; // LESS_EQUAL
        assert_eq!(apply_words(cmp, -0.5).1, Verdict::Comparison);

        let mut point = linear_sampler(0.0);
        point[0] = 0x0; // MIN_MAG_MIP_POINT
        assert_eq!(apply_words(point, -0.5).1, Verdict::Point);

        let mut flat = linear_sampler(0.0);
        flat[12] = 0.0f32.to_bits();
        assert_eq!(apply_words(flat, -0.5).1, Verdict::FlatLod);

        let mut aniso = linear_sampler(0.0);
        aniso[0] = 0x55; // ANISOTROPIC
        let (out_a, va) = apply_words(aniso, -0.5);
        assert_eq!(va, Verdict::Changed);
        assert!((f32::from_bits(out_a[4]) - (-0.5)).abs() < 1e-6);
    }
}
