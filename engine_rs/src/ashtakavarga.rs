//! Ashtakavarga (BAV, SAV, trikona and ekadhipatya shodhana, pinda).
//! Tables and verse refs: content/reference/ashtakavarga.yaml.
//! A chart is the sign (0 = Aries) of each contributor: the seven planets then the lagna (CONTRIBUTORS order).

use crate::*;

pub const CONTRIBUTORS: [&str; 8] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn", "lagna"];
pub type Signs = [usize; 8];

// Benefic places: row = whose ashtakavarga, column = contributor (CONTRIBUTORS order), bit h = house h from it.
// BPHS 66.43-68 (rows sun..saturn, lagna); BJ 9.1-7 differs in the Moon's and Venus's rows.
const BPHS: [[u16; 8]; 8] = [
    [
        0b0111110010110,
        0b0110001001000,
        0b0111110010110,
        0b1111001101000,
        0b0101001100000,
        0b1000011000000,
        0b0111110010110,
        0b1110001011000,
    ], // sun
    [
        0b0110111001000,
        0b0111011001010,
        0b0110001101100,
        0b0110110111010,
        0b0110110010110,
        0b0111010111000,
        0b0100001101000,
        0b0110001001000,
    ], // moon
    [
        0b0110001101000,
        0b0100001001000,
        0b0110110010110,
        0b0100001101000,
        0b1110001000000,
        0b1100101000000,
        0b0111110010010,
        0b0110001001010,
    ], // mars
    [
        0b1101001100000,
        0b0110101010100,
        0b0111110010110,
        0b1111001101010,
        0b1100101000000,
        0b0101100111110,
        0b0111110010110,
        0b0110101010110,
    ], // mercury
    [
        0b0111110011110,
        0b0101010100100,
        0b0110110010110,
        0b0111001110110,
        0b0110110011110,
        0b0111001100100,
        0b1000001101000,
        0b0111011110110,
    ], // jupiter
    [
        0b1100100000000,
        0b1101100111110,
        0b1101001011000,
        0b0101001101000,
        0b0111100100000,
        0b0111100111110,
        0b0111100111000,
        0b0101100111110,
    ], // venus
    [
        0b0110110010110,
        0b0100001001000,
        0b1110001101000,
        0b1111101000000,
        0b1100001100000,
        0b1100001000000,
        0b0100001101000,
        0b0110001011010,
    ], // saturn
    [
        0b1110001011000,
        0b1110001001000,
        0b0110001001010,
        0b0110101010110,
        0b0111011110110,
        0b0001100111110,
        0b0110001011010,
        0b0110001001000,
    ], // lagna
];
const BJ_MOON: [u16; 8] = [
    0b0110111001000,
    0b0110011001010,
    0b0111001101100,
    0b0110110111010,
    0b1110110010010,
    0b0111010111000,
    0b0100001101000,
    0b0110001001000,
];
const BJ_VENUS: [u16; 8] = [
    0b1100100000000,
    0b1101100111110,
    0b1101001101000,
    0b0101001101000,
    0b0111100100000,
    0b0111100111110,
    0b0111100111000,
    0b0101100111110,
];
const RASI_MANA: [u32; 12] = [7, 10, 8, 4, 10, 5, 7, 8, 9, 5, 11, 12]; // BPHS 69.1-4
const GRAHA_MANA: [u32; 7] = [5, 5, 8, 5, 10, 7, 5]; // BPHS 70.1-6

fn row(planet: usize, table: &str) -> Result<&'static [u16; 8], String> {
    match (table, planet) {
        ("bphs", _) => Ok(&BPHS[planet]),
        ("bj", 1) => Ok(&BJ_MOON),
        ("bj", 5) => Ok(&BJ_VENUS),
        ("bj", 0..=6) => Ok(&BPHS[planet]),
        _ => Err(format!("no {table} table for {}", CONTRIBUTORS[planet])),
    }
}

/// Benefic points of contributor `planet`'s (index in CONTRIBUTORS) ashtakavarga in each sign.
pub fn bav(chart: &Signs, planet: usize, table: &str) -> Result<[u32; 12], String> {
    let mut out = [0; 12];
    for (c, &mask) in row(planet, table)?.iter().enumerate() {
        for h in 1..=12 {
            if mask >> h & 1 == 1 {
                out[(chart[c] + h - 1) % 12] += 1;
            }
        }
    }
    Ok(out)
}

/// Sarvashtakavarga (BPHS 72.1-2).
pub fn sav(chart: &Signs, table: &str) -> Result<[u32; 12], String> {
    let mut out = [0; 12];
    for p in 0..7 {
        for (o, x) in out.iter_mut().zip(bav(chart, p, table)?) {
            *o += x;
        }
    }
    Ok(out)
}

/// BPHS 72.3-5.
pub fn sav_grade(points: u32) -> &'static str {
    if points > 30 {
        "favourable"
    } else if points < 25 {
        "adverse"
    } else {
        "medium"
    }
}

/// BJ 9.8 / BPHS 70.
pub fn bindu_verdict(points: u32) -> &'static str {
    if points > 4 {
        "favourable"
    } else if points < 4 {
        "unfavourable"
    } else {
        "balanced"
    }
}

/// BPHS 67.4-5 trikona shodhana; raman_rule_12: Raman XXVI.12 (two zeros remove the third).
pub fn trikona(fig: &[u32; 12], raman_rule_12: bool) -> [u32; 12] {
    let mut out = *fig;
    for g in [[0, 4, 8], [1, 5, 9], [2, 6, 10], [3, 7, 11]] {
        let zeros = g.iter().filter(|&&s| fig[s] == 0).count();
        if raman_rule_12 && zeros == 2 {
            for s in g {
                out[s] = 0;
            }
        } else if zeros == 0 {
            let m = g.iter().map(|&s| fig[s]).min().unwrap();
            for s in g {
                out[s] = fig[s] - m;
            }
        }
    }
    out
}

/// BPHS 68.1-6 ekadhipatya shodhana; `occupied[s]`: sign s holds one of the seven planets.
pub fn ekadhipatya(fig: &[u32; 12], occupied: &[bool; 12]) -> [u32; 12] {
    let mut out = *fig;
    for (a, b) in [(0, 7), (1, 6), (2, 5), (8, 11), (9, 10)] {
        // signs of Mars, Venus, Mercury, Jupiter, Saturn
        let (fa, fb, oa, ob) = (out[a], out[b], occupied[a], occupied[b]);
        if fa == 0 || fb == 0 || (oa && ob) {
            continue;
        } // 68.2a, 68.3a
        if !oa && !ob {
            // 68.2b, 68.5a
            let m = if fa == fb { 0 } else { fa.min(fb) };
            out[a] = m;
            out[b] = m;
            continue;
        }
        let (fo, free) = if oa { (fa, b) } else { (fb, a) };
        out[free] = if fo < out[free] { fo } else { 0 }; // 68.4a, 68.4b, 68.5b
    }
    out
}

/// BAV after trikona then ekadhipatya shodhana.
pub fn reduce(chart: &Signs, planet: usize, table: &str, raman_rule_12: bool) -> Result<[u32; 12], String> {
    let mut occ = [false; 12];
    for p in 0..7 {
        occ[chart[p]] = true;
    }
    Ok(ekadhipatya(&trikona(&bav(chart, planet, table)?, raman_rule_12), &occ))
}

/// (rasi pinda, graha pinda, yoga pinda), BPHS 69.1-4, 70.1-6.
pub fn pinda(chart: &Signs, reduced: &[u32; 12]) -> (u32, u32, u32) {
    let rasi = reduced.iter().zip(RASI_MANA).map(|(f, m)| f * m).sum::<u32>();
    let graha = (0..7).map(|p| reduced[chart[p]] * GRAHA_MANA[p]).sum::<u32>();
    (rasi, graha, rasi + graha)
}

/// Sidereal signs of the seven planets and the lagna, with the same chart conventions as `chart` in lib.rs.
pub fn chart_signs(jd_ut: f64, lat: f64, lon: f64, aya: Ayanamsa) -> Result<Signs, String> {
    let c = chart(jd_ut, lat, lon, aya)?;
    let mut out = [0; 8];
    for p in 0..7 {
        out[p] = pyfloordiv(c.planets[p].lon, 30.0) as usize;
    }
    out[7] = pyfloordiv(c.cusps[0].lon, 30.0) as usize;
    Ok(out)
}
