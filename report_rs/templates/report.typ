// A report = its model's pages in the order the astrologer chose (d.spec.pages); each page below reads only
// /data.json. Client models leave sensitive/broad yogas out of the key list (report_rs builds it).
#import "/common.typ": *

#let moon = d.planets.at(1)
#let note(t) = text(size: 7.5pt, fill: luma(90), t)

#let lords-of(p) = gab(p.sign_lord) + " / " + gab(p.star_lord) + " / " + gab(p.sub_lord)
#let kp-lords(p) = lords-of(p) + " / " + gab(p.subsub_lord)

#let pages = (
  cover: () => {
    v(1fr)
    if theme == "traditional" { align(center, text(size: 30pt, fill: accent, "ॐ")); v(6pt) }
    align(center, text(size: if small { 18pt } else { 24pt }, weight: "bold", fill: accent, L("title_" + d.spec.model)))
    v(16pt)
    align(center, text(size: 15pt, weight: "bold", d.spec.client_name))
    v(4pt)
    align(center, d.spec.birth_local + " · " + d.spec.place)
    if family.len() > 0 {
      v(12pt)
      align(center, grid(columns: 2, column-gutter: 12pt, row-gutter: 0.9em, align: (right, left), ..family))
    }
    v(2fr)
    pagebreak(weak: true)
  },

  birth: () => { section(L("birth_details")); birth-table },

  charts: () => { section(L("charts")); charts-row },

  // Chandra lagna: the rasi chart turned to start from the Moon's sign
  chandra: () => { section(L("chandra")); chart-row((moon.sign, rasi-bodies, L("chandra"))) },

  // Sripati bhavas (Raman, Manual ch. X): planets placed by bhava, between its sandhis, not by sign
  bhava_chalit: () => {
    let ch = d.bhava_chalit
    section(L("bhava_chalit"))
    let bodies = ((0, lagna-label),) + d.planets.enumerate().map(((i, p)) => (ch.bhavas.at(i + 1) - 1,
      text(fill: pcol(p.id), gab(p.id) + text(size: 0.72em, " " + str(calc.floor(p.deg)) + "°") + if is-retro(p) { retro })))
    align(center, chart(d.spec.chart_style, ch.madhya_signs.at(0), bodies, L("bhava_chalit_short"), cusps: ch.madhya_signs))
    v(6pt)
    let at(x) = rashi(calc.floor(x / 30)) + " " + dms(calc.rem(x, 30))
    let in-bhava(h) = { let ps = d.planets.enumerate().filter(((i, p)) => ch.bhavas.at(i + 1) == h + 1).map(((i, p)) => graha(p.id))
      if ps.len() == 0 { "" } else { ps.join(", ") } }
    tbl(columns: (auto, auto, auto, 1fr),
      table.header(strong(L("bhava")), strong(L("sandhi_start")), strong(L("madhya")), strong(L("planets"))),
      ..range(12).map(h => (str(h + 1), at(ch.sandhis.at(h)), at(ch.madhyas.at(h)), in-bhava(h))).flatten())
    note(L("bhava_chalit_note"))
  },

  positions: () => {
    section(L("positions"))
    tbl(columns: (auto, auto, auto, 1fr, auto, auto),
      table.header(strong(L("planet")), strong(L("sign")), strong(L("degree")), strong(L("nakshatra")), strong(L("house")), strong(L("dignity"))),
      ..d.planets.map(p => (pcell(p), rashi(p.sign), dms(p.deg),
        nak(p.nakshatra) + " " + str(p.pada), str(p.house), dignity(p.dignity))).flatten())
  },

  positions_lords: () => {
    section(L("positions"))
    tbl(columns: (auto, auto, auto, auto, auto, auto, auto, 1fr),
      table.header(..("planet", "sign", "degree", "nakshatra", "pada", "house", "dignity", "lords").map(k => strong(L(k)))),
      ..(d.lagna,).map(p => (term("lagna"), rashi(p.sign), dms(p.deg), nak(p.nakshatra), str(p.pada), "1", "", lords-of(p))).flatten(),
      ..d.planets.map(p => (pcell(p), rashi(p.sign), dms(p.deg), nak(p.nakshatra),
        str(p.pada), str(p.house), dignity(p.dignity), lords-of(p))).flatten())
  },

  avakhada: () => {
    section(L("avakhada"))
    let value(r) = if r.id in ("sign_lord", "star_lord") { graha(r.en) } else if r.id == "sign" { rashi(moon.sign) }
      else if lang == "hi" and r.hi != "" { r.hi } else { r.en }
    // the engine's citations are English: a column in English, one line of book names otherwise
    let en = lang == "en"
    // key-value lines as the birth details around it, not a boxed table
    grid(columns: if en { (auto, auto, 1fr) } else { (auto, 1fr) }, column-gutter: 12pt, row-gutter: 0.9em,
      ..d.avakhada.map(r => (strong(L("av_" + r.id)), value(r)) + if en { (note(r.source),) } else { () }).flatten())
    if not en { note(L("av_sources")) }
  },

  panchang: () => {
    let p = d.panchang
    section(L("panchang"))
    let tithi = g.tithis.items.find(x => x.n == p.tithi)
    let karana = g.karanas.items.find(x => x.id == p.karana)
    grid(columns: (auto, 1fr), column-gutter: 12pt, row-gutter: 0.9em,
      strong(L("vara")), tr(g.varas.items.at(p.vara)),
      strong(L("tithi")), tr(tithi) + ", " + tr(gl("pakshas", p.paksha)),
      strong(L("nakshatra")), nak(p.nakshatra),
      strong(L("yoga")), tr(g.yogas.items.at(p.yoga - 1)),
      strong(L("karana")), if karana == none { p.karana } else { tr(karana) },
      strong(L("sunrise")), p.sunrise + " " + p.zone,
      strong(L("sunset")), p.sunset + " " + p.zone,
    )
  },

  vargas: () => {
    section(L("vargas"))
    let cols = (tab("lagna"),) + d.planets.map(p => gab(p.id))
    tbl(columns: (auto,) + (1fr,) * 10, align: (x, _) => if x == 0 { left } else { center },
      table.header(strong(L("varga")), ..cols.map(strong)),
      ..d.vargas.map(v => (v.id + " " + varga-name(v.id),) + v.cells.map(x =>
        if x.sign != none { rab(x.sign) } else { "(" + gab(x.lord) + ")" })).flatten())
    let lordly = d.vargas.filter(v => v.cells.any(x => x.sign == none)).map(v => v.id)
    if lordly.len() > 0 { note(L("varga_lord_note").replace("{ids}", lordly.join(", "))) }
  },

  shadbala: () => {
    section(L("shadbala"))
    let keys = ("sthana", "dig", "kala", "cheshta", "naisargika", "drik", "total", "rupas", "required")
    tbl(columns: (auto,) + (1fr,) * 10, align: (x, _) => if x == 0 { left } else { right },
      // the two long headers abbreviated, spelt out below
      table.header(strong(L("planet")), ..keys.map(k => strong(L(if k in ("naisargika", "required") { k + "_ab" } else { k }))), strong(L("strong"))),
      ..d.shadbala.map(s => (graha(s.id),) + keys.map(k => fix(s.at(k), if k == "rupas" { 2 } else { 1 }))
        + (if s.strong == none { "–" } else if s.strong { L("strong_yes") } else { L("strong_no") },)).flatten())
    note(("naisargika", "required").map(k => L(k + "_ab") + " = " + L(k)).join(" · "))
  },

  ashtakavarga: () => {
    section(L("ashtakavarga"))
    tbl(columns: (auto,) + (1fr,) * 12, align: (x, _) => if x == 0 { left } else { center },
      table.header(strong(L("planet")), ..range(12).map(i => strong(rab(i)))),
      ..d.ashtakavarga.bav.map(((id, pts)) => (graha(id),) + pts.map(str)).flatten(),
      strong(L("sav")), ..d.ashtakavarga.sav.map(x => strong(str(x))))
  },

  dasha_current: () => {
    section(dated(L("current_dasha")))
    current-dasha
    let cur = d.dashas.current
    let maha = if cur.len() > 0 { d.dashas.periods.find(p => p.start == cur.at(0).start) }
    // the antardashas as a table, the running one bold and marked
    if maha != none {
      v(3pt)
      block(breakable: false, tbl(columns: 2, table.header(strong(level("antar")), strong(L("from_to"))),
        ..maha.sub.map(a => {
          let on = running(1, a)
          let b(x) = if on { strong(x) } else { x }
          (b([#if on [#now-tri ]#text(fill: pcol(a.lord), graha(a.lord))]), b([#a.start – #a.end#if on [ #now-mark]]))
        }).flatten()))
    }
  },

  // the running period marked (bold, ▸, "now"), a duration bar per mahadasha
  dasha_table: () => {
    section(dated(L("dasha_table")))
    [#L("balance"): #graha(d.dashas.periods.at(0).lord) #span-text(d.dashas.balance_years) \ ]
    current-dasha
    v(4pt)
    let total = d.dashas.periods.last().end_jd - d.dashas.periods.first().start_jd
    set text(size: 7.5pt)
    grid(columns: (1fr,) * if small { 2 } else { 3 }, gutter: 8pt,
      ..d.dashas.periods.map(m => block(breakable: false)[
        #let on = running(0, m)
        #text(weight: if on { "bold" } else { "regular" })[#if on [#now-tri ]#graha(m.lord) #m.start – #m.end#if on [ #now-mark]] \
        #box(width: 100% * (m.end_jd - m.start_jd) / total * 4, height: 2.5pt, fill: if on { accent } else { luma(180) }) \
        #for a in m.sub [#if on and running(1, a) [#now-tri *#graha(a.lord)* #h(1fr) *#a.start* #now-mark] else [#graha(a.lord) #h(1fr) #a.start] \ ]
      ]))
  },

  kp: () => {
    section(L("kp"))
    tbl(columns: 4, table.header(strong(L("cusp")), strong(L("sign")), strong(L("degree")), strong(L("kp_lords"))),
      ..d.kp.cusps.enumerate().map(((i, x)) => (str(i + 1), rashi(x.sign), dms(x.deg), kp-lords(x))).flatten())
    note(L("kp_cusps"))
    v(6pt)
    tbl(columns: (auto, auto, auto, auto, 1fr),
      table.header(..("planet", "sign", "degree", "nakshatra", "kp_lords").map(k => strong(L(k)))),
      ..d.kp.planets.map(p => (pcell(p), rashi(p.sign), dms(p.deg),
        nak(p.nakshatra) + " " + str(p.pada), kp-lords(p))).flatten())
    // significators as the app's KP table: a labelled column per level, planets in their colours, empty cells blank,
    // a strong planet (no planet in its star) bold and underlined
    let tok(id) = { let x = text(fill: pcol(id), gab(id)); if id in d.kp.strong { underline(strong(x)) } else { x } }
    v(6pt)
    block(breakable: false, {
      tbl(columns: (auto,) + (1fr,) * 4,
        table.header(strong(L("house")), ..range(1, 5).map(i => strong(L("kp_l" + str(i))))),
        ..d.kp.significators.enumerate().map(((i, lv)) => (str(i + 1),) + lv.map(x => x.map(tok).join(" "))).flatten())
      note(L("kp_strong"))
    })
    // ruling planets at the report's moment, strongest first, full names in planet colours (the app's hero)
    v(6pt)
    block(breakable: false, {
      strong(L("kp_rp").replace("{date}", d.kp.rp_at))
      linebreak()
      d.kp.ruling.map(p => text(fill: pcol(p), graha(p))).join(" · ")
      if d.kp.rejected.len() > 0 { linebreak(); L("kp_rejected") + ": " + d.kp.rejected.map(p => text(fill: pcol(p), graha(p))).join(", ") }
      linebreak()
      note(L("kp_rp_note"))
    })
  },

  transit: () => {
    let t = d.transit
    section(L("transit").replace("{date}", t.date))
    tbl(columns: (auto, auto, auto, auto, auto, 1fr),
      table.header(..("planet", "sign", "degree", "from_lagna", "from_moon", "result").map(k => strong(L(k)))),
      ..t.rows.map(r => (pcell(r), rashi(r.sign), dms(r.deg), str(r.from_lagna),
        str(r.from_moon), L("gochara_" + r.status))).flatten())
    note(L("transit_note"))
  },

  yogas_key: () => {
    section(L("key_yogas"))
    yoga-note
    if d.key_yogas.len() == 0 { L("no_yogas") }
    for y in d.key_yogas {
      block(breakable: false, above: 8pt, below: 0pt)[#strong(y.name)#yoga-flags(y) \ #y.text]
    }
    if d.yogas_omitted > 0 { v(6pt); note(str(d.yogas_omitted) + " " + L("omitted")) }
  },

  yogas: () => {
    section(L("yogas"))
    yoga-note
    if d.yogas.len() == 0 { L("no_yogas") }
    for y in d.yogas {
      block(breakable: false, above: 8pt, below: 0pt)[
        #strong(y.name) #text(size: 8pt, fill: luma(100), "· " + y.category)#yoga-flags(y) \
        #y.text \
        #text(size: 7.5pt, fill: luma(80), y.sources.join("; "))
      ]
    }
  },

  // Readings (content/phal): headings per placement, our text, the source in small print; the Hindi draft in a Hindi
  // report (said once). Sensitive readings are already left out unless ticked (report_rs).
  phal: () => {
    let groups = d.phal.groups
    let txt(r) = if lang == "hi" and r.text_hi != "" { r.text_hi } else { r.text }
    let bhava(n) = L("bhava_ord").at(n - 1)
    let sub(title) = block(sticky: true, above: 12pt, below: 5pt, text(weight: "bold", size: 10.5pt, fill: accent, title))
    // Devanagari matras need more room under a bold heading
    let head(title) = block(sticky: true, above: if lang == "en" { 9pt } else { 11pt }, below: if lang == "en" { 4pt } else { 7pt }, strong(title))
    // a reading: why it applies to this chart (the facts behind its condition), the text, its sources
    let one(r, fill: black) = {
      let why = if lang == "hi" { r.reason_hi } else { r.reason }
      block(above: if lang == "en" { 5pt } else { 6pt }, below: 0pt, [
        #if why != "" [#strong(L("phal_why")) #why#(if lang == "hi" { "। " } else { ". " })]#text(fill: fill, txt(r)) \
        #text(size: 7pt, fill: luma(90), r.sources.join(" · "))])
    }
    let kind(title) = block(sticky: true, above: 7pt, below: 0pt, text(size: 8.5pt, weight: "bold", fill: accent, title))
    // general reading, then what supports, what to watch (with a fixed word when both fire), then timing
    let body(g) = {
      // what the house or the dasha is about, set apart in grey before the chart's own readings
      if g.intro != none { one(g.intro, fill: luma(75)) }
      let of-tone(ts) = g.readings.filter(r => r.tone in ts)
      let (fav, watch) = (of-tone(("favourable",)), of-tone(("challenging",)))
      for r in of-tone(("neutral", "mixed")) { one(r) }
      if fav.len() > 0 { kind(L("phal_supports")); for r in fav { one(r) } }
      if watch.len() > 0 { kind(L("phal_watch")); for r in watch { one(r) } }
      if fav.len() > 0 and watch.len() > 0 { block(above: 5pt, below: 0pt, emph(L("phal_both"))) }
      let timing = of-tone(("timing",))
      if timing.len() > 0 { kind(L("phal_timing")); for r in timing { one(r) } }
      if g.more > 0 { block(above: 4pt, below: 0pt, note(L("phal_more").replace("{n}", str(g.more)))) }
      if g.intro == none and g.readings.len() == 0 { block(above: 3pt, below: 0pt, note(L("phal_none"))) }
    }
    let of(kind) = groups.filter(g => g.kind == kind)
    section(L("phal"))
    note(L("phal_intro"))
    if lang == "hi" and d.spec.draft_notice and groups.any(g => g.readings.any(r => r.hi_draft)) { linebreak(); note(L("phal_draft_note")) }
    set par(justify: lang == "en")
    for g in of("lagna") { sub(L("phal_lagna_sec")); head(L("phal_lagna").replace("{sign}", rashi(g.sign))); body(g) }
    for g in of("nakshatra") { sub(L("phal_nak_sec")); head(L("phal_nak").replace("{nak}", nak(g.nakshatra)).replace("{pada}", str(g.pada))); body(g) }
    sub(L("phal_planets_sec"))
    for g in of("planet") {
      head(L("phal_planet").replace("{planet}", graha(g.planet)).replace("{house}", bhava(g.house)).replace("{sign}", rashi(g.sign)))
      body(g)
    }
    sub(L("phal_houses_sec"))
    for g in of("house") {
      head(L("phal_house").replace("{house}", bhava(g.house)).replace("{sign}", rashi(g.sign))
        .replace("{planet}", graha(g.planet)).replace("{lhouse}", bhava(g.lord_house)))
      body(g)
    }
    let dashas = of("maha") + of("antar").filter(g => g.current)
    if dashas.len() > 0 { sub(dated(L("phal_dasha_sec"))) }
    for g in dashas {
      let t = if g.kind == "maha" { L("phal_maha") } else { L("phal_antar").replace("{maha}", graha(g.maha)) }
      head([#t.replace("{planet}", graha(g.planet)).replace("{a}", g.start).replace("{b}", g.end)#if g.current [ #now-mark]])
      body(g)
    }
    let next = of("antar").filter(g => not g.current)
    if next.len() > 0 { sub(L("phal_next")) }
    for g in next {
      head(L("phal_antar").replace("{maha}", graha(g.maha)).replace("{planet}", graha(g.planet)).replace("{a}", g.start).replace("{b}", g.end))
      body(g)
    }
    // the transits at the report's time: the intro on the first, each planet until it leaves its sign
    let gochar = of("gochar")
    if gochar.len() > 0 { sub(dated(L("phal_gochar_sec").replace("{date}", gochar.first().start))) }
    for g in gochar {
      head(if g.end == "" { graha(g.planet) } else { L("phal_gochar").replace("{planet}", graha(g.planet)).replace("{b}", g.end) })
      body(g)
    }
  },

  match: () => {
    let m = d.match
    let p = d.spec.partner
    let (gn, bn) = if m.native_is_groom { (d.spec.client_name, p.name) } else { (p.name, d.spec.client_name) }
    section(L("match"))
    let mine = (d.lagna.sign, rasi-bodies, d.spec.client_name)
    let theirs = (m.partner_lagna.sign, bodies-of(m.partner_lagna, m.partner_planets), p.name)
    if m.native_is_groom { chart-row(mine, theirs) } else { chart-row(theirs, mine) }
    let pts(x) = if calc.fract(x) == 0 { str(int(x)) } else { str(x) }
    // the score hero: total, verdict, whose Moon is where
    v(6pt)
    align(center, block(stroke: 0.6pt + accent, inset: 8pt, radius: 3pt, {
      text(size: 20pt, weight: "bold", fill: accent, pts(m.total) + " / 36")
      h(10pt)
      text(size: 11pt, weight: "bold", L(if m.auspicious { "auspicious" } else { "not_auspicious" }))
      linebreak()
      let mo(x) = rashi(x.at(0)) + ", " + nak(x.at(1)) + " " + L("pada") + " " + str(x.at(2))
      text(size: 8.5pt, L("groom") + " " + gn + ": " + mo(m.moons.at(0)) + " · " + L("bride") + " " + bn + ": " + mo(m.moons.at(1)))
    }))
    let kv(v) = if v.at(0) == "sign" { rashi(int(v.at(1))) } else if v.at(0) == "nak" { nak(int(v.at(1))) }
      else if v.at(0) == "graha" { graha(v.at(1)) } else { L("kv_" + v.at(1)) }
    let dosha(id) = m.doshas.find(x => x.at(0) == id)
    v(6pt)
    tbl(columns: (auto, 1fr, 1fr, auto, auto, auto), align: (x, _) => if x in (3, 4) { right } else { left },
      table.header(..("koota", "groom", "bride", "points", "max", "dosha").map(k => strong(L(k)))),
      ..m.kootas.map(k => (L("k_" + k.id), kv(k.groom), kv(k.bride), pts(k.points), pts(k.max),
        { let x = dosha(k.id); if x == none { "" } else if x.at(1).len() > 0 { L("dosha_cancelled") } else { L("dosha") } })).flatten(),
      strong(L("total")), "", "", strong(pts(m.total)), strong("36"), "")
    for (id, why, cite) in m.doshas {
      [#strong(L("k_" + id) + " " + L("dosha")): #if why.len() > 0 { L("cancelled") + ": " + why.map(L).join(", ") + " (" + cite + ")" } else { L("not_cancelled") } \ ]
    }
    for n in m.notes [#L("note_" + n) \ ]
    v(4pt)
    let man(x) = if not x.in_houses { L("manglik_no").replace("{h}", str(x.house)) }
      else if x.present { L("manglik_yes").replace("{h}", str(x.house)) }
      else { L("manglik_relieved").replace("{h}", str(x.house)).replace("{p}", x.relief.map(graha).join(", ")) }
    if m.manglik != none [
      #strong(L("manglik")): #L("groom") #man(m.manglik.at(0))#"; "#L("bride") #man(m.manglik.at(1))#". "#L(if m.manglik_cancelled { "manglik_both" } else if m.manglik_dosha { "manglik_one" } else { "manglik_neither" }) \
    ]
    [#strong(L("dashakoota")): #L("dashakoota_result").replace("{n}", str(m.dashakoota_agreements)) #L(if m.dashakoota_pass { "pass" } else { "fail" }) \ ]
    v(4pt)
    note(L("match_sources"))
  },

  notes: () => {
    section(L("notes"))
    for _ in range(if small { 10 } else { 14 }) { v(16pt); line(length: 100%, stroke: 0.3pt + luma(170)) }
  },

  provenance: () => {
    section(L("provenance"))
    set text(size: 8pt)
    block(breakable: false, tbl(columns: (auto, 1fr), ..d.provenance.items.map(x => (x.at(1), x.at(2))).flatten()))
  },
)

#let report() = setup(L("title_" + d.spec.model), {
  for p in d.spec.pages { pages.at(p)() }
  // at the foot of the last page: the calculation line (unless the provenance page says it) beside the closing block
  let calc = "provenance" not in d.spec.pages
  if calc or prepared != none {
    v(1fr)
    grid(columns: (1fr, auto), column-gutter: 16pt, align: bottom,
      if calc { line(length: 100%, stroke: 0.4pt + luma(170)); text(size: 7.5pt, fill: luma(90), calc-line) },
      prepared)
  }
})
