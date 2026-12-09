# Rule set

These are the yogas, readings and reference tables that the app and the PDF reports use. Every `text` is original
wording, written for professional astrologers. The conditions and citations record what the classical texts say.

```
content/yogas/*.yaml            named yogas, one file per family or source
content/interpretations/*.yaml  condition -> indication rules (house and lord placements, karakamsa)
content/reference/*.yaml        the reference tables the engine reads (sign lords, dignities, relationships, Jaimini); a source per table
content/i18n/glossary.yaml      English, IAST and Hindi names for the UI
content/phal/*.yaml             client-facing readings (phal) for PDF reports, same rule fields and conditions
```

The yoga and interpretation files and the glossary are compiled into the app (`app/rust/build.rs`). The phal
files and the yogas are also compiled into the reports (`report_rs`).

## Phal (client readings)
`content/phal/` holds fuller readings (40-80 words, 2-4 sentences) written for clients' PDF reports. They use the
same fields and condition language as `content/interpretations/`. `content/phal/README.md` describes each file.

## Rule fields
```yaml
- id: ruchaka                    # unique across content/, snake_case
  name: Ruchaka Yoga             # yogas only
  category: mahapurusha          # yogas only
  classical: true                # yogas only; false = modern/popular rule (Chandra-Mangala, Budha-Aditya, Kala Sarpa ...)
  topic: health                  # interpretations only
  tier: primary                  # primary = checked against a classical text; secondary = modern author only, or not yet verified
  verified: true                 # condition checked against a primary verse; false always goes with tier: secondary
  sensitive: false               # death, longevity, widowhood, morality, family loss: left out of client reports unless chosen
  broad: false                   # fires in most charts: left out of client reports unless chosen
  partial: true                  # optional: the condition encodes only part of the classical rule
  needs: [strength]              # optional: waits for a primitive the engine lacks; the engine skips the rule
  yields_to: [other_id]          # optional: if both fire, only the listed rule is reported
  condition: {...}               # condition language below
  source:                        # citations: book + chapter/verse or page
    - {book: "Phaladeepika", ref: "6.1"}
  text: "..."                    # original wording
  text_hi: "..."                 # Hindi
  hi_status: draft               # draft until the Hindi has been reviewed
  note: to confirm               # optional, for the astrologer: an open question or a clause left out
```

`text`: for a yoga, how it forms (and its result where the classical source states one); for an interpretation, the
indication. Use plain modern English, concise and neutral. Never quote or closely paraphrase a translation.

## Condition language
`engine_rs/src/rules.rs` evaluates the conditions. Houses are whole-sign. The main primitives:
`all` / `any` / `not` / `n_of`, `house_of`, `lord_in`, `count`, `joined`, `same_sign`, `dignity`, `exchange`,
`association`, `aspected_by` / `aspect_count`, `sign_count`, `vargottama`, `navamsa_in`, `moon_phase`, `day_birth`,
`native_sex`, `strong` / `weak` (shadbala minimum, BPHS 27.32-33), `retrograde`, `combust` (Surya Siddhanta 9.6-9
orbs), `any_planet` / `all_planets`, lord references `lord_N` / `lord_N_from_REF`, `{dispositor: X}`, Jaimini tokens
(karakas, `arudha_N`, `upapada`, `karakamsa`, special lagnas) and upagraha tokens (`mandi`, `dhuma`, ...). The doc
comments in `rules.rs` define each one. A primitive whose input is missing (no birth moment, no shadbala) makes the
rule not computable, and the rule is skipped.

## Tests
The rule files are checked by the Rust tests: `cargo test` in `engine_rs` (the evaluator), `app/rust` (every rule
over fixed sample charts) and `report_rs` (the readings in reports).
