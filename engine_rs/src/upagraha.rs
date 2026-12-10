//! Upagrahas. Sun-based five (Phaladeepika 25.5); time-based PD 25.2-4 (Mandi,
//! Yamakantaka, Ardhaprahara, Kala) and BPHS 3.66-70 Gulika (token "mandi").

use crate::*;

pub const SUN_BASED: [&str; 5] = ["dhuma", "vyatipata", "parivesha", "indrachapa", "upaketu"];
pub const TIME_BASED: [&str; 5] = ["mandi", "mandi_pd", "yamakantaka_pd", "ardhaprahara_pd", "kala_pd"];
// PD 25.2-4: ghatikas for a day birth, Sunday..Saturday (rows: TIME_BASED[1..])
const GHATIKAS: [[u32; 7]; 4] =
    [[26, 22, 18, 14, 10, 6, 2], [18, 14, 10, 6, 2, 26, 22], [14, 10, 6, 2, 26, 22, 18], [2, 26, 22, 18, 14, 10, 6]];

/// PD 25.5 from the Sun's sidereal longitude.
pub fn sun_based(sun: f64) -> [f64; 5] {
    let dhuma = pymod(sun + 133.0 + 1.0 / 3.0, 360.0);
    let vyatipata = pymod(360.0 - dhuma, 360.0);
    let parivesha = pymod(vyatipata + 180.0, 360.0);
    let indrachapa = pymod(360.0 - parivesha, 360.0);
    [dhuma, vyatipata, parivesha, indrachapa, pymod(indrachapa + 16.0 + 2.0 / 3.0, 360.0)]
}

/// Latest sunrise at or before jd, the sunset after it, the next sunrise, weekday (0 = Sunday) of that sunrise. Lock held.
fn day_frame(jd: f64, lat: f64, lon: f64, sunrise: &str) -> Result<(f64, f64, f64, usize), String> {
    let ev = |t| panchang::sun_events_locked(t, lat, lon, sunrise);
    let (mut rise, mut sset, mut nxt) = ev(jd - 1.0)?;
    if rise > jd {
        (rise, sset, nxt) = ev(jd - 2.0)?;
    }
    while nxt <= jd {
        (rise, sset, nxt) = ev(rise + 0.01)?;
    }
    Ok((rise, sset, nxt, ((rise + 0.5 + lon / 360.0) as i64 + 1).rem_euclid(7) as usize))
}

/// Sidereal ascendant in `aya` (the shadbala chart's). Lock held.
fn ascendant_locked(jd: f64, lat: f64, lon: f64, aya: Ayanamsa) -> f64 {
    shadbala::madhyas_locked(jd, lat, lon, aya).1
}

/// Longitudes of the time-based upagrahas (TIME_BASED order) for a birth at jd, sidereal in `aya` (default Lahiri).
pub fn time_based(jd: f64, lat: f64, lon: f64, sunrise: &str, aya: Ayanamsa) -> Result<[f64; 5], String> {
    let _g = swe_lock();
    let (rise, sset, nxt, w) = day_frame(jd, lat, lon, sunrise)?;
    let day = jd < sset;
    let parts = &panchang::day_parts(w, rise, sset, nxt)[if day { 0 } else { 1 }];
    let mut out = [ascendant_locked(panchang::part_of(parts, "saturn").0, lat, lon, aya), 0.0, 0.0, 0.0, 0.0];
    for (k, g) in GHATIKAS.iter().enumerate() {
        let g = g[if day { w } else { (w + 4) % 7 }] as f64; // night: the 5th weekday's value (25.2, 25.4)
                                                             // ASSUMPTION: the night scales with the night's own length
        let t = if day { rise + g / 30.0 * (sset - rise) } else { sset + g / 30.0 * (nxt - sset) };
        out[k + 1] = ascendant_locked(t, lat, lon, aya);
    }
    Ok(out)
}
