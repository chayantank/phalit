//! Avakhada chakra (the birth-particulars table of a Hindi kundli) from the Moon. Table lookups only, each with its
//! source below. Abbreviations as in matchmaking.rs; MDH = Mahidhara's Hindi tika of MC (Venkateshwar 1907), whose
//! p.42 "nakshatra chakra" prints syllables, gana, yoni and nadi per star.
//! Gaps, left out because no book or KB rule gives them: paya (metal), and vashya as a sign class (MC 6.23 gives
//! vashya only between two signs; the BJ 1.17 / BPHS 4 footedness classes disagree on Cancer and name no Avakhada
//! classes).

use crate::matchmaking::{Moon, GANA, NADI, VARNA_RANK, YONI};
use crate::SIGN_LORDS;

/// Vimshottari order from Ashvini (BPHS 46.12-16; content/reference/dashas.yaml).
const NAK_LORDS: [&str; 9] = ["ketu", "venus", "sun", "moon", "mars", "rahu", "jupiter", "saturn", "mercury"];

/// Name syllable per pada, Ashvini 1 .. Revati 4: MDH p.42 "avakahada chakra" column; the same series in PD on
/// MC 5.11 (p.173, "chu che cho la ..."), nine padas per sign. Abhijit's row (ju je jo kha) is not used: 27 x 4.
/// PD reads Krittika a i u e short; MDH (used) long.
const SYLLABLES: [(&str, &str); 108] = [
    ("चू", "Chu"),
    ("चे", "Che"),
    ("चो", "Cho"),
    ("ला", "La"),
    ("ली", "Li"),
    ("लू", "Lu"),
    ("ले", "Le"),
    ("लो", "Lo"),
    ("आ", "A"),
    ("ई", "I"),
    ("ऊ", "U"),
    ("ए", "E"),
    ("ओ", "O"),
    ("वा", "Va"),
    ("वी", "Vi"),
    ("वू", "Vu"),
    ("वे", "Ve"),
    ("वो", "Vo"),
    ("का", "Ka"),
    ("की", "Ki"),
    ("कू", "Ku"),
    ("घ", "Gha"),
    ("ङ", "Nga"),
    ("छ", "Chha"),
    ("के", "Ke"),
    ("को", "Ko"),
    ("हा", "Ha"),
    ("ही", "Hi"),
    ("हू", "Hu"),
    ("हे", "He"),
    ("हो", "Ho"),
    ("डा", "Da"),
    ("डी", "Di"),
    ("डू", "Du"),
    ("डे", "De"),
    ("डो", "Do"),
    ("मा", "Ma"),
    ("मी", "Mi"),
    ("मू", "Mu"),
    ("मे", "Me"),
    ("मो", "Mo"),
    ("टा", "Ta"),
    ("टी", "Ti"),
    ("टू", "Tu"),
    ("टे", "Te"),
    ("टो", "To"),
    ("पा", "Pa"),
    ("पी", "Pi"),
    ("पू", "Pu"),
    ("षा", "Sha"),
    ("णा", "Na"),
    ("ठा", "Tha"),
    ("पे", "Pe"),
    ("पो", "Po"),
    ("रा", "Ra"),
    ("री", "Ri"),
    ("रू", "Ru"),
    ("रे", "Re"),
    ("रो", "Ro"),
    ("ता", "Ta"),
    ("ती", "Ti"),
    ("तू", "Tu"),
    ("ते", "Te"),
    ("तो", "To"),
    ("ना", "Na"),
    ("नी", "Ni"),
    ("नू", "Nu"),
    ("ने", "Ne"),
    ("नो", "No"),
    ("या", "Ya"),
    ("यी", "Yi"),
    ("यू", "Yu"),
    ("ये", "Ye"),
    ("यो", "Yo"),
    ("भा", "Bha"),
    ("भी", "Bhi"),
    ("भू", "Bhu"),
    ("धा", "Dha"),
    ("फा", "Pha"),
    ("ढा", "Dha"),
    ("भे", "Bhe"),
    ("भो", "Bho"),
    ("जा", "Ja"),
    ("जी", "Ji"),
    ("खी", "Khi"),
    ("खू", "Khu"),
    ("खे", "Khe"),
    ("खो", "Kho"),
    ("गा", "Ga"),
    ("गी", "Gi"),
    ("गू", "Gu"),
    ("गे", "Ge"),
    ("गो", "Go"),
    ("सा", "Sa"),
    ("सी", "Si"),
    ("सू", "Su"),
    ("से", "Se"),
    ("सो", "So"),
    ("दा", "Da"),
    ("दी", "Di"),
    ("दू", "Du"),
    ("झा", "Jha"),
    ("ञ", "Nya"),
    ("था", "Tha"),
    ("दे", "De"),
    ("दो", "Do"),
    ("चा", "Cha"),
    ("ची", "Chi"),
];

const VARNA: [(&str, &str); 4] =
    [("Shudra", "शूद्र"), ("Vaishya", "वैश्य"), ("Kshatriya", "क्षत्रिय"), ("Brahmin", "ब्राह्मण")];
const YONI_NAMES: [(&str, &str); 14] = [
    ("Horse", "अश्व"),
    ("Buffalo", "महिष"),
    ("Lion", "सिंह"),
    ("Elephant", "गज"),
    ("Sheep", "मेष"),
    ("Monkey", "वानर"),
    ("Mongoose", "नकुल"),
    ("Serpent", "सर्प"),
    ("Deer", "मृग"),
    ("Dog", "श्वान"),
    ("Cat", "मार्जार"),
    ("Rat", "मूषक"),
    ("Tiger", "व्याघ्र"),
    ("Cow", "गौ"),
];
const GANA_NAMES: [(&str, &str); 3] = [("Deva", "देव"), ("Manushya", "मनुष्य"), ("Rakshasa", "राक्षस")];
const NADI_NAMES: [(&str, &str); 3] = [("Adi", "आदि"), ("Madhya", "मध्य"), ("Antya", "अन्त्य")];
/// Sign element by sign % 4.
const TATVA: [(&str, &str); 4] = [("Fire", "अग्नि"), ("Earth", "पृथ्वी"), ("Air", "वायु"), ("Water", "जल")];
const YUNJA: [(&str, &str); 3] = [("Purva", "पूर्व"), ("Madhya", "मध्य"), ("Para", "पर")];
const PLANETS: [(&str, &str); 9] = [
    ("sun", "सूर्य"),
    ("moon", "चन्द्र"),
    ("mars", "मंगल"),
    ("mercury", "बुध"),
    ("jupiter", "गुरु"),
    ("venus", "शुक्र"),
    ("saturn", "शनि"),
    ("rahu", "राहु"),
    ("ketu", "केतु"),
];

/// (id, source) for each row, in table order.
pub const SOURCES: [(&str, &str); 10] = [
    ("varna", "MC 6.22 (moon sign)"),
    ("yoni", "MC 6.25-26 (moon star)"),
    ("gana", "MC 6.29-30 (moon star)"),
    ("nadi", "MC 6.34, MM vivaha 7 (moon star)"),
    ("tatva", "BPHS 4.7-23 (8 signs); P.V.R. Narasimha Rao, Vedic Astrology 2.2.5 (Leo, Virgo, Libra, Scorpio)"),
    ("yunja", "MC vivaha, verse after 6.40, PD p.265"),
    ("syllable", "MDH p.42; PD on MC 5.11 p.173"),
    ("sign_lord", "BPHS 4.7-23"),
    ("star_lord", "BPHS 46.12-16 (Vimshottari order)"),
    ("sign", "moon sign"),
];

/// Attributes with no source in our books or KB.
pub const GAPS: [&str; 2] = ["paya", "vashya"];

/// One row per SOURCES entry: (id, English or Latin value, Hindi value, source).
pub fn avakhada(m: &Moon) -> Vec<(&'static str, String, String, &'static str)> {
    let planet = |p: &str| {
        PLANETS.iter().find(|x| x.0 == p).map_or((p.to_string(), p.to_string()), |x| (x.0.into(), x.1.into()))
    };
    let pair = |x: (&str, &str)| (x.0.to_string(), x.1.to_string());
    let yunja = match m.nak {
        26 | 0..=4 => 0,
        5..=16 => 1,
        _ => 2,
    }; // Revati-Mrigashira, Ardra-Anuradha, Jyeshtha-U.Bhadra
    let syl = SYLLABLES[m.nak * 4 + m.pada - 1];
    let vals = [
        pair(VARNA[VARNA_RANK[m.sign] as usize]),
        pair(YONI_NAMES[YONI[m.nak] as usize]),
        pair(GANA_NAMES[GANA[m.nak] as usize]),
        pair(NADI_NAMES[NADI[m.nak] as usize]),
        pair(TATVA[m.sign % 4]),
        pair(YUNJA[yunja]),
        (syl.1.into(), syl.0.into()),
        planet(SIGN_LORDS[m.sign]),
        planet(NAK_LORDS[m.nak % 9]),
        (crate::SIGNS[m.sign].into(), String::new()),
    ];
    SOURCES.iter().zip(vals).map(|(s, (en, hi))| (s.0, en, hi, s.1)).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn row(m: Moon, id: &str) -> (String, String) {
        avakhada(&m).into_iter().find(|r| r.0 == id).map(|r| (r.1, r.2)).unwrap()
    }

    #[test]
    fn spot_checks_against_the_sources() {
        let m = |sign, nak, pada| Moon { sign, nak, pada, navamsa: 0 };
        // Ashvini 1 (Aries): chu, kshatriya, horse, deva, adi, fire, purva, Mars, Ketu
        let a = avakhada(&m(0, 0, 1));
        let v: Vec<&str> = a.iter().map(|r| r.1.as_str()).collect();
        assert_eq!(v, ["Kshatriya", "Horse", "Deva", "Adi", "Fire", "Purva", "Chu", "mars", "ketu", "aries"]);
        assert_eq!(a[6].2, "चू");
        assert_eq!(row(m(11, 26, 4), "syllable"), ("Chi".into(), "ची".into())); // Revati 4
        assert_eq!(row(m(9, 21, 1), "syllable").1, "खी"); // Shravana 1, Abhijit skipped
        assert_eq!(row(m(7, 17, 1), "yunja").0, "Para"); // Jyeshtha
        assert_eq!(row(m(2, 5, 1), "yunja").0, "Madhya"); // Ardra
        assert_eq!(row(m(3, 7, 2), "star_lord").0, "saturn"); // Pushya
    }
}
