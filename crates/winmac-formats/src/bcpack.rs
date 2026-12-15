//! BCPack texture decoding via `fast-bcpack` 0.2.0 (vodka#470, MIT/Apache-2.0).
//! BC2 needs separate tables that the title does not use.

pub use fast_bcpack::TABLES_SIZE;
use fast_bcpack::{bc6h, bc7, format::Mode, rans};

/// The tables WinMac ships with (see [`Tables::parse`]).
const BUILTIN: &[u8] = include_bytes!("bcpack-tables.bin");

/// The variable naming another table file (see [`Tables::from_user_file`]).
pub const TABLES_VAR: &str = "WINMAC_BCPACK_TABLES";

/// Output size threshold kept for compatibility with callers/benches.
pub const PIPELINE_BYTES: usize = 256 << 10;

#[rustfmt::skip]
#[allow(dead_code)]
#[path = "bcpack/reference.rs"]
mod reference;

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Error {
    Fast(fast_bcpack::Error),
    Custom(reference::Error),
}

impl std::fmt::Display for Error {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::Fast(e) => e.fmt(f),
            Self::Custom(e) => e.fmt(f),
        }
    }
}

impl std::error::Error for Error {}

/// `WINMAC_BCPACK_OLD_BC7=1`: read the BC7 dictionary's indices as before
/// the fix (skip the word after the widths, 31 indices), for an A/B.
pub fn old_bc7_reading() -> bool {
    std::env::var_os("WINMAC_BCPACK_OLD_BC7").is_some_and(|v| v == "1")
}

enum TablesInner {
    Fast(fast_bcpack::Tables),
    /// Non-MDU tables (e.g. synthetic uniform-model test tables in dstorage unit tests).
    Custom(reference::Tables),
}

/// The format's constant tables.
pub struct Tables(TablesInner);

impl Tables {
    /// The tables WinMac ships with.
    pub fn builtin() -> Result<Self, Error> {
        Self::parse(BUILTIN)
    }

    /// Another table file, which `WINMAC_BCPACK_TABLES` names, in place of the built-in tables.
    pub fn from_user_file() -> Result<Option<Self>, String> {
        let Some(path) = std::env::var_os(TABLES_VAR).filter(|p| !p.is_empty()) else {
            return Ok(None);
        };
        let shown = std::path::Path::new(&path).display().to_string();
        let bytes = std::fs::read(&path).map_err(|e| format!("{TABLES_VAR}={shown}: {e}"))?;
        Self::parse(&bytes)
            .map(Some)
            .map_err(|e| format!("{TABLES_VAR}={shown}: {e}"))
    }

    pub fn parse(bytes: &[u8]) -> Result<Self, Error> {
        Self::parse_with(bytes, old_bc7_reading())
    }

    pub fn parse_with(bytes: &[u8], old_bc7: bool) -> Result<Self, Error> {
        let fast = if !old_bc7 || bytes.len() != TABLES_SIZE {
            fast_bcpack::Tables::parse(bytes)
        } else {
            // The legacy reader skipped the first i16 after the two widths and
            // zero-filled the last index. Apply this before width normalization.
            const INDICES: usize = 50 + 2;
            const ENTRY: usize = INDICES + 32 * 2;
            let mut patched = bytes.to_vec();
            for entry in patched[TABLES_SIZE - 255 * ENTRY..].chunks_exact_mut(ENTRY) {
                entry.copy_within(INDICES + 2.., INDICES);
                entry[ENTRY - 2..].fill(0);
            }
            fast_bcpack::Tables::parse(&patched)
        };
        match fast {
            Ok(tables) => Ok(Self(TablesInner::Fast(tables))),
            Err(fast_err) => match reference::Tables::parse_with(bytes, old_bc7) {
                Ok(custom) => Ok(Self(TablesInner::Custom(custom))),
                Err(_) => Err(Error::Fast(fast_err)),
            },
        }
    }
}

/// Unpacks `src` (BC number `bc`, 1 and 3-7) into `dst`, whose length gives
/// the block count. Ignores trailing source bytes.
pub fn decode(bc: u8, src: &[u8], dst: &mut [u8], tables: &Tables) -> Result<(), Error> {
    match &tables.0 {
        TablesInner::Fast(fast) => match fast_bcpack::decode(bc, src, dst, fast) {
            Err(error) if matches!(bc, 6 | 7) && !dst.is_empty() && dst.len().is_multiple_of(16) => {
                decode_controls(bc, src, dst, fast, error)
            }
            result => result,
        }
        .map_err(Error::Fast),
        TablesInner::Custom(custom) => reference::decode(bc, src, dst, custom).map_err(Error::Custom),
    }
}

impl Tables {
    #[cfg(test)]
    fn fast_ref(&self) -> &fast_bcpack::Tables {
        match &self.0 {
            TablesInner::Fast(t) => t,
            TablesInner::Custom(_) => unreachable!("parity tests use MDU tables"),
        }
    }

}

/// The reference ignores BC7's reserved control bit and writes the valid
/// prefix before reporting an undefined BC6H/BC7 control. Retry only on failure.
#[cold]
fn decode_controls(
    bc: u8,
    src: &[u8],
    dst: &mut [u8],
    tables: &fast_bcpack::Tables,
    error: fast_bcpack::Error,
) -> Result<(), fast_bcpack::Error> {
    let mode = if bc == 6 { Mode::Bc6h } else { Mode::Bc7 };
    let Ok(mut lanes) = rans::decode_slice(src, mode.alphabet_bits(), dst.len() / 8) else {
        return Err(error);
    };
    let invalid = lanes.lane(15).chunks_exact(2).position(|pair| {
        if bc == 6 {
            pair[0] >= 14
        } else {
            tables.bc7.control[bc7::control_code(pair[0], pair[1])].is_none()
        }
    });
    if let Some(block) = invalid {
        if block == 0 {
            return Err(error);
        }
        let keep = block * 2;
        for lane in 1..lanes.lanes {
            let start = lane * lanes.target;
            lanes.symbols.copy_within(start..start + keep, lane * keep);
        }
        lanes.target = keep;
        lanes.symbols.truncate(lanes.lanes * keep);
    }
    let blocks = if bc == 6 {
        bc6h::assemble(&lanes, &tables.bc6h)?.blocks
    } else {
        bc7::assemble(&lanes, &tables.bc7).blocks
    };
    dst[..blocks.len()].copy_from_slice(&blocks);
    if invalid.is_some() {
        Err(error)
    } else {
        Ok(())
    }
}

#[cfg(test)]
mod parity;
