# Phal (interpretation) content

Readings for client PDF reports. Every `text` is our own wording, anchored in the classical verses cited in `source`.
Hindi (`text_hi`) is a draft translation (`hi_status: draft`) until an astrologer reviews it.

## Dasha phal (Vimshottari)

```
content/phal/dasha_maha.yaml    mahadasha results: intro, general principles, functional nature, house-lord dashas, per-planet readings
content/phal/dasha_antar.yaml   antardasha results: intro, Laghu Parashari principles, all 81 maha-antar pairs
```

### Entry fields
```yaml
- id: phal_da_sun_moon_good      # unique across content/; phal_dm_ = mahadasha entry, phal_da_ = antardasha entry
  maha: sun                      # mahadasha lord, or `any` (applies to every lord), or null (intro)
  antar: moon                    # antardasha lord; null in dasha_maha.yaml; `any` = every sub-period
  topic: general                 # intro | general | career | wealth | family | health | timing | spirituality | longevity
  tier: primary                  # every entry cites BPHS, Phaladeepika or Laghu Parashari; Raman is cited only alongside
  tone: favourable               # favourable | challenging | mixed | timing | neutral: what the result means (layout below)
  sensitive: false               # true = death/maraka, serious illness, confinement etc.: professional mode only
  partial: true                  # optional: the condition encodes only part of the verse (the note says which part)
  needs: [dasha_lord_binding]    # present iff the condition uses a placeholder (below)
  condition: {...}               # optional; none = always shown for this maha/antar (the `_general` entries)
  source:                        # 1-3 citations, same format as content/interpretations/bphs_bhava.yaml
  - {book: '...', ref: '52.4-6'}
  text: ...                      # English, client-facing unless sensitive; states the result only (see "Text and reason")
  text_hi: ...                   # Hindi draft
  hi_status: draft
  note: ...                      # optional: disagreements between texts, what the condition leaves out, ASSUMPTIONs
```

### Selecting entries
For a running period (maha M, antar A): take every entry whose `maha` is M or `any` and whose `antar` is A or `any`
(dasha_antar.yaml), plus the dasha_maha.yaml entries whose `maha` is M or `any`. Entries without `condition` always
apply; the others apply when their condition is true on the natal chart. Hide `sensitive: true` entries in client mode.
Several entries can fire for one period and some deliberately disagree (each such `note` says so); the report should
show them together rather than pick one.

### Text, reason and layout
A conditional entry's `text` states only the result, never its condition: most conditions are OR-lists ("exalted, in its
own sign ... or in the 3rd or 11th") and a recap would assert branches that are false for the chart. The report and the
app print the chart's own facts before the text instead (report_rs/src/phal.rs `reason`, en and hi): the branches of the
condition that are true, as the chart's actual values ("In this chart: Saturn is debilitated in Aries, in the 11th
house"). Facts the heading already states (a planet's house and sign, a house lord's placement) are left out. Texts may
keep conditional wording where they give different results for different branches ("with a debilitated Moon, ...").

`tone` groups the readings under each heading: general (neutral, mixed), "What supports" (favourable), "What to watch"
(challenging), then timing; when both supports and watch fire, a fixed sentence says the texts give both pictures and
the outcome rests on the whole chart and the astrologer's judgement. Sensitive entries are challenging. The client
brief prints a summary (a few readings of each group per heading, primary before secondary, "+n more"); the
traditional kundli and the app show every reading.

### Placeholders: `maha_lord`, `antar_lord` (needs: dasha_lord_binding)
Conditions use the ordinary condition language of `engine_rs/src/rules.rs` (content/README.md)
and nothing new, except two placeholder planet names:
- `maha_lord` = the mahadasha lord, `antar_lord` = the antardasha lord.

**Binding (to be implemented by the integrator):** before evaluating, replace every string value equal to `maha_lord` /
`antar_lord` anywhere in the condition (including inside lists such as `with: [antar_lord]`) by the planet name
(`sun` ... `ketu`), then call `Engine(core, chart).eval(condition)` on the natal chart. After substitution every
condition is a normal condition; all were evaluated this way on 300 random charts for every relevant planet binding.
A few entries name a planet directly (e.g. `sign_count: {planets: [rahu], ...}`) because the nodes have no dignities in
core.yaml; those carry no placeholder and no `needs`.

Primitives used: `all/any/not`, `house_of` (from `lagna` or from `maha_lord`), `dignity`, `navamsa_dignity`, `owns`,
`joined`, `aspected_by`, `in_set`, `sign_count`, `degree_in_sign`, `moon_phase`, `exchange`.

### Conventions
- "Strong / weak" house-lord entries (phal_dm_any_lordN_*): strong = not in the 6th/8th/12th and not debilitated or in an
  enemy's sign (Phaladeepika 20.14); weak = the opposite. Combustion is not encoded in these entries (the engine's `combust` primitive came later).
- Functional benefic/malefic, yogakaraka and maraka follow Laghu Parashari (v.6-13, 15-21, 23-28, 29-42).
- Node dignities (Rahu exalted Taurus, moolatrikona Gemini, own Aquarius/alt. Virgo; Ketu exalted and own Scorpio,
  moolatrikona Sagittarius, alt. own Pisces) come from BPHS 47.34-39 and are written as explicit signs.
- Not encoded anywhere: position of the dasha lord at the start of the dasha (BPHS 47.5-6, 48.8: transit), combustion,
  shadbala strength, retrograde reversal of timing (47.3-4), Phaladeepika 19.8 Moon-phase thirds.

### Sources
- Brihat Parashara Hora Shastra: ch. 47-48, ch. 51-60.
- Phaladeepika: ch. 19-21.
- Laghu Parashari (Udu Dasha Pradipa): verses 1-42 (cited as v.N with chapter).
- B.V. Raman, Hindu Predictive Astrology, ch. XXIV (pp. 140-171): secondary, always next to a classical citation.

## Graha and lagna phal

```
content/phal/graha_bhava.yaml   each graha in each house from the lagna (whole-sign): phal_gb_<planet>_<house>
content/phal/graha_rashi.yaml   each graha in each sign: phal_gr_<planet>_<sign>
content/phal/lagna.yaml         each rising sign: phal_lagna_<sign>
```

Fields as in `content/interpretations/bphs_bhava.yaml` plus `tone` (no `maha`/`antar`); every condition uses existing
primitives only (`house_of`, `sign_count`, `moon_phase`, `joined`, `same_sign`, `aspected_by`, `degree_in_sign`,
`dignity`, `count`, `all/any/not`), so the engine evaluates them unchanged. One base entry per placement, plus:
- **modifiers** with their own condition where a source gives one: the rising sign for the Sun, Moon and Saturn on the
  ascendant (BJ 20.1/20.4/20.9, PD 8.1/8.20), waxing/waning Moon on the ascendant (PD 8.5), the Moon in each sign
  aspected by each planet (BJ 19.1-3, `phal_gr_moon_<sign>_asp_<planet>`), the Sun at its exaltation degree (BJ 18.1
  note), and Raman's conditional cautions (e.g. Saturn with the Moon in the 4th, Gemini lagna with malefics);
- **`*_sens` companions**: same condition as the base entry, carrying the hard classical statements (longevity, loss of
  family members, children, marriage, morality) with `sensitive: true`, so the client text stays balanced.

Rahu and Ketu in signs have no per-sign verse in these sources: those 24 entries follow Raman's rule (the node gives the
results of its sign lord, HPA p.134), PD 8.34 (Rahu like Saturn, Ketu like Mars) and BPHS 47.34-39 node dignities;
they are `tier: secondary`. `note:` records where the sources disagree.

Sources: Brihat Jataka ch. 17-20; Phaladeepika ch. 8-9; B.V. Raman, Hindu Predictive Astrology ch. XVIII, XXI, XXII
(printed pages); Brihat Parashara Hora Shastra 47.34-39.

## Janma nakshatra and gochar phal

```
content/phal/nakshatra.yaml   the Moon's birth nakshatra: phal_nk_<nakshatra> (27), phal_nk_<nakshatra>_sens (8)
content/phal/gochar.yaml      transits from the natal Moon: phal_go_<planet>_<house> (108), rules, Saturn notes, _sens
```
Both are in report_rs/src/phal.rs `FILES`: the janma nakshatra follows the lagna (selected by condition; the heading
names the star and pada), the current transits follow the dashas (`transit_groups`: houses from engine_rs
transits.rs at the report's time or the app's time cursor; the summary detail keeps Saturn, the nodes and Jupiter).

### Janma nakshatra (`nakshatra.yaml`)
Fields as graha_rashi.yaml plus `nakshatra: <name>` (names as `content/reference/dashas.yaml: nakshatras`). There is no
nakshatra primitive, so `condition` is built from existing ones: `sign_count` (Moon in the sign) and `degree_in_sign`
(min inclusive, max exclusive) over the star's 13 deg 20 min span, with an `any` of two parts for the stars that cross a
sign boundary. Checked against floor(lon / 13.333) on 20,000 random Moon longitudes; the bounds are the doubles nearest k/3, so
the Aries boundaries agree with engine_rs `lords` exactly (report_rs tests; elsewhere only last-bit float edges differ).
The integrator may instead match `nakshatra:` against the computed janma nakshatra; both select the same entry.
- `tone`: favourable (17), mixed (8), challenging (2: Ardra, Ashlesha). `_sens` companions (same condition, `tone:
  challenging`, `sensitive: true`) carry the classical moral statements (other people's partners, theft, cruelty) for
  Bharani, Krittika, Rohini, Ardra, Ashlesha, Hasta, Chitra, Jyeshtha.
- Pada-level readings: none. None of these sources gives them (gap).
- Sources: Brihat Jataka 16.1-14 (Brihat Samhita 100.1-14 is the same verse set), Jataka Parijata 9.85-91,
  Raman HPA ch. XXXVI pp. 276-277 (secondary).
  Saravali has no per-nakshatra chapter.

### Gochar (`gochar.yaml`): not natal conditions
Each entry is selected by the **current transit**: gochar entries have no `condition`.
```yaml
- id: phal_go_saturn_3
  topic: transit                 # intro | transit | timing; _sens entries: longevity | health | marriage | children | father
  planet: saturn                 # sun ... ketu; a list (any of them) or null for rule entries
  house_from_moon: 3             # 1-12 counted from the natal Moon's sign (1 = that sign); a list = any of them; null
  vedha: 12                      # optional: the obstructing house for this favourable position (PD 26.3-8)
  tone: favourable               # houses in transits.yaml `favourable` = favourable, others challenging; mixed where texts differ
  ...
```
**Selection:** for each transiting planet P in house H from the natal Moon, show `phal_go_<P>_<H>` (and `_sens` in
professional mode). **Vedha:** if the entry has `vedha: V` and any planet other than P is in house V at the same time
(the seven planets only; Sun-Saturn and Moon-Mercury never obstruct each other), the favourable result is withheld:
show the entry as obstructed, with `phal_go_vedha`. The same tables, Raman's variant cells and the reverse vedha are in
`content/reference/transits.yaml` (engine_rs transits.rs already computes them), so the integrator
can take `vedha` from either. Rule entries (`planet: null`) are general text for the transit page: `phal_go_intro`,
`phal_go_vedha`, `phal_go_strength` (PD 26.30-32), `phal_go_ashtakavarga` (PD 26.41), `phal_go_sign_part` (PD 26.25),
`phal_go_remedies` (BS 103.47-48).
- `phal_go_saturn_sadesati` (`house_from_moon: [12, 1, 2]`) and `phal_go_saturn_dhaiya` (`[4, 8]`) explain the popular
  terms calmly and point to the per-house readings: neither name nor the 7.5-year grouping is in any classical text
  consulted (`not_sourced` in content/reference/transits.yaml), so they add no result of their own.
- `phal_go_danger_26_33_sens`: any of `planet` in any of `house_from_moon`. `phal_go_danger_26_34_sens`: field
  `placements: {planet: house}`; Sastri reads "all at once", the Sanskrit separate placements (transits.yaml
  `danger_houses_26_34`), so use the same reading as the engine.
- Ketu (`tier: secondary`): no house-by-house verse in PD or BS. Raman p.264 reads Ketu like Mars, PD 26.2 counts the
  nodes' good houses like the Sun's; tone follows PD 26.2, the text follows Mars, and the 10th is `mixed`.
- Not covered (gaps): BPHS has no gochara chapter; nakshatra gochara, Latta and Sarvatobhadra (PD 26.26-29, 26.35-48)
  are not written up; no vedha for Rahu and Ketu.
- Sources: Phaladeepika ch. 26; Brihat Samhita ch. 103 in the Sanskrit numbering (= ch. 104 in some editions; Iyer's
  1884 English translation lacks it); Raman HPA ch. XXXIV pp. 254-264.
