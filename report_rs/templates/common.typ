// Shared helpers. All report values come from /data.json (never spliced into markup); labels from the glossary.
#let d = json("/data.json")
#let g = yaml("/glossary.yaml")
#let labels = yaml("/labels.yaml")
#let lang = d.spec.lang
// Themes: Plain (sans, hairlines, the app's saffron), Traditional (serif, maroon, ॐ, framed pages),
// Saffron (saffron bands and cream headers). Black and white drops every colour.
#let theme = d.spec.theme
#let bw = d.spec.bw
#let accent = if bw { black } else if theme == "traditional" { rgb("#7a1f1f") } else { rgb("#9c4a00") }
#let head-fill = if bw { luma(232) } else if theme == "traditional" { rgb("#f3e6e6") } else if theme == "saffron" { rgb("#fbe3c4") } else { luma(242) }
#let small = d.spec.paper == "a5"
#let chart-size = if small { 5.9cm } else { 8cm }

#let L(k) = { let e = labels.at(k); e.at(lang, default: e.en) }
#let tr(item) = item.at(lang, default: item.en)
#let gl(sec, id) = g.at(sec).items.find(x => x.id == id)
#let graha(id) = tr(gl("grahas", id))
#let ab(item) = item.abbr.at(lang, default: item.abbr.en)
#let gab(id) = ab(gl("grahas", id))
#let rashi(i) = tr(g.rashis.items.at(i))
#let rab(i) = ab(g.rashis.items.at(i))
#let nak(i) = tr(g.nakshatras.items.at(i))
#let term(id) = tr(gl("chart_terms", id))
#let tab(id) = ab(gl("chart_terms", id))
#let level(id) = tr(g.dashas.levels.find(x => x.id == id))
#let varga-name(id) = tr(gl("vargas", id))

#let pad2(n) = if n < 10 { "0" + str(n) } else { str(n) }
// 16°36′ from degrees within a sign, truncated as on screen (rounding can show 30°00′, i.e. the next sign)
#let dms(x) = { let m = calc.floor(x * 60 + 1e-9); str(calc.div-euclid(m, 60)) + "°" + pad2(calc.rem-euclid(m, 60)) + "′" }
// 23°51′11″ from degrees
#let dms3(x) = {
  let s = int(calc.floor(x * 3600 + 1e-9)) // truncated, as on screen
  str(calc.div-euclid(s, 3600)) + "°" + pad2(calc.rem-euclid(calc.div-euclid(s, 60), 60)) + "′" + pad2(calc.rem-euclid(s, 60)) + "″"
}
// 26°54′N 75°47′E (truncated, as the app's rail)
#let latlon(lat, lon) = {
  let dm(v, pos, neg) = { let a = calc.abs(v); str(calc.floor(a)) + "°" + pad2(calc.floor(calc.rem(a * 60, 60))) + "′" + if v < 0 { neg } else { pos } }
  dm(lat, "N", "S") + " " + dm(lon, "E", "W")
}
#let fix(x, n) = {
  if x == none { return "–" }
  let s = str(calc.round(x, digits: n))
  if n > 0 and not s.contains(".") { s += "." + "0" * n }
  s
}
#let dignity(id) = if id == "" { "" } else if id.starts-with("great") { L(id) } else { term(id) }
// as on screen (chart_data.dart): ℞; Hindi and Tamil the glossary's letter (व)
#let retro = if lang == "en" { "℞" } else { tab("retrograde") }
// mean nodes always move backwards: marking them retrograde says nothing (the app's charts leave it off too)
#let is-retro(p) = p.retro and (d.spec.true_node or p.id not in ("rahu", "ketu"))
// the app's light-theme planet colours (theme.dart); black and white prints black
#let planet-colours = (sun: "#B43C0A", moon: "#6D28D9", mars: "#B91C1C", mercury: "#13702F", jupiter: "#806000",
  venus: "#BE185D", saturn: "#1D4ED8", rahu: "#44403C", ketu: "#7A5230")
#let pcol(id) = if bw or id not in planet-colours { black } else { rgb(planet-colours.at(id)) }
// a planet in a table cell, as the app's PlanetCell: in its colour, ℞ inside the cell
#let pcell(p) = text(fill: pcol(p.id), graha(p.id) + if is-retro(p) { " " + retro })
// the running period: bold, ▸ and "now"; the ▸ is drawn, the bundled fonts lack the glyph
#let now-tri = box(polygon(fill: accent, (0pt, 0pt), (0.5em, 0.3em), (0pt, 0.6em)))
#let now-mark = text(weight: "bold", fill: accent, L("now"))
// no hyphenation in cells ("Nais-argika")
#let tbl(..args) = { set text(hyphenate: false); table(stroke: (if theme == "plain" { 0.3pt } else { 0.4pt }) + luma(170),
  // Indic matras need the taller rows
  inset: (x: 4pt, y: if lang == "en" { 2.5pt } else { 3.5pt }), fill: (_, y) => if y == 0 { head-fill }, ..args) }
// sticky: a heading never ends a page alone; Saffron sets it on a band
#let section(title) = block(sticky: true, above: 10pt, below: 6pt, if theme == "saffron" and not bw {
  block(width: 100%, fill: accent, inset: (x: 6pt, y: 4pt), radius: 2pt, text(weight: "bold", size: 11pt, fill: white, title))
} else { text(weight: "bold", size: 12pt, fill: accent, title) })

// ---------------------------------------------------------------- charts
// Unit-square geometry, the same as app/lib/charts/chart_geometry.dart (see its README for sources).
#let tl = (0, 0); #let tr_ = (1, 0); #let br = (1, 1); #let bl = (0, 1)
#let t = (.5, 0); #let r = (1, .5); #let b = (.5, 1); #let l = (0, .5); #let c = (.5, .5)
#let qtl = (.25, .25); #let qtr = (.75, .25); #let qbr = (.75, .75); #let qbl = (.25, .75)
// North: houses 1..12, counter-clockwise from the top diamond; sign numbers near the inner corner.
#let north = (
  (t, qtr, c, qtl), (tl, t, qtl), (tl, qtl, l), (l, qtl, c, qbl), (l, qbl, bl), (bl, qbl, b),
  (b, qbl, c, qbr), (b, qbr, br), (br, qbr, r), (r, qbr, c, qtr), (r, qtr, tr_), (tr_, qtr, t),
)
#let north-num = ((.5, .44), (.25, .195), (.195, .25), (.44, .5), (.195, .75), (.25, .805),
  (.5, .56), (.75, .805), (.805, .75), (.56, .5), (.805, .25), (.75, .195))
// South: fixed signs, Pisces top-left, Aries next, clockwise. (row, col) per sign.
#let south-cells = ((0, 1), (0, 2), (0, 3), (1, 3), (2, 3), (3, 3), (3, 2), (3, 1), (3, 0), (2, 0), (1, 0), (0, 0))
#let south = south-cells.map(((row, col)) => {
  let (x, y) = (col / 4, row / 4)
  ((x, y), (x + .25, y), (x + .25, y + .25), (x, y + .25))
})
// East: fixed signs, Aries top-centre, anti-clockwise; corner squares split by a diagonal from the outer corner.
#let (e, f) = (1 / 3, 2 / 3)
#let east = (
  ((e, 0), (f, 0), (f, e), (e, e)), ((e, 0), (0, 0), (e, e)), ((0, e), (0, 0), (e, e)),
  ((0, e), (e, e), (e, f), (0, f)), ((0, f), (0, 1), (e, f)), ((e, 1), (0, 1), (e, f)),
  ((e, f), (f, f), (f, 1), (e, 1)), ((f, 1), (1, 1), (f, f)), ((1, f), (1, 1), (f, f)),
  ((f, e), (1, e), (1, f), (f, f)), ((1, e), (1, 0), (f, e)), ((f, 0), (1, 0), (f, e)),
)
#let centroid(p) = (p.map(x => x.at(0)).sum() / p.len(), p.map(x => x.at(1)).sum() / p.len())
#let span(p, k) = calc.max(..p.map(x => x.at(k))) - calc.min(..p.map(x => x.at(k)))

// bodies: array of (sign 0..11, label); cells are houses (North) or signs (South/East).
// cusps (a bhava chart): the sign of each house's madhya, house 1 first; bodies are then (house 0..11, label). North
// numbers its houses with these signs; South/East put a house's bodies in the box of its madhya's sign.
#let chart(style, lagna, bodies, title, size: chart-size, cusps: none) = box(width: size, height: size, {
  let s = size
  let cells = if style == "north" { north } else if style == "south" { south } else { east }
  let at(p) = (p.at(0) * s, p.at(1) * s)
  let mid(x, y, w, body) = place(center + horizon, dx: (x - .5) * s, dy: (y - .5) * s, box(width: w * s, align(center, body)))
  for (i, p) in cells.enumerate() {
    place(polygon(stroke: 0.7pt + luma(60), ..p.map(at)))
    let sign = if style != "north" { i } else if cusps == none { calc.rem(lagna + i, 12) } else { cusps.at(i) }
    let here = if cusps == none { bodies.filter(x => x.at(0) == sign) } else if style == "north" { bodies.filter(x => x.at(0) == i) }
      else { bodies.filter(x => cusps.at(x.at(0)) == sign) }
    let here = here.map(x => x.at(1))
    let (cx, cy) = centroid(p)
    // triangles: about half their width at the label's height, never under 0.17 (the narrow side triangles, clear of the sign numbers)
    let w = if p.len() == 3 { calc.max(.17, span(p, 0) * .55) } else { span(p, 0) * .86 }
    let cx = calc.clamp(cx, w / 2 + .01, 1 - w / 2 - .01) // inside the chart square
    // labels at body size or larger, each kept on one line
    mid(cx, cy, w, text(size: if small { 9.5pt } else { 10.5pt }, here.map(box).join(h(0.35em))))
    if style == "north" {
      let (nx, ny) = north-num.at(i)
      mid(nx, ny, .1, text(size: 7pt, fill: luma(110), str(sign + 1)))
    } else {
      let (x0, y0) = (calc.min(..p.map(x => x.at(0))), calc.min(..p.map(x => x.at(1))))
      if p.len() == 4 { place(dx: x0 * s + 2pt, dy: y0 * s + 1.5pt, text(size: 7pt, fill: luma(110), rab(sign))) }
    }
  }
  if style == "south" {
    // lagna: a diagonal across the cell's top-left corner
    let (x0, y0) = south.at(lagna).at(0)
    place(line(start: (x0 * s, y0 * s + 12pt), end: (x0 * s + 12pt, y0 * s), stroke: 0.7pt + accent))
  }
  if style != "north" { mid(.5, .5, .3, text(size: 8.5pt, weight: "bold", title)) }
})

// The rasi and navamsa bodies (lagna first) as chart labels.
#let lagna-label = text(fill: accent, weight: "bold", tab("lagna"))
// "Sa 16°℞" as the app's chart: the abbreviation in the planet's colour, the degree smaller
#let bodies-of(lagna, planets) = ((lagna.sign, lagna-label),) + planets.map(p => (p.sign,
  text(fill: pcol(p.id), gab(p.id) + text(size: 0.72em, " " + str(calc.floor(p.deg)) + "°") + if is-retro(p) { retro })))
#let rasi-bodies = bodies-of(d.lagna, d.planets)
#let varga(id) = d.vargas.find(v => v.id == id)
#let varga-bodies(id) = {
  let v = varga(id)
  ((v.cells.at(0).sign, lagna-label),) + d.planets.enumerate().map(((i, p)) => (v.cells.at(i + 1).sign, text(fill: pcol(p.id), gab(p.id))))
}
// charts side by side, each titled under it: ((lagna sign, bodies, title), ...)
#let chart-row(..cs) = {
  let cs = cs.pos()
  grid(columns: (1fr,) * cs.len(), align: center, gutter: 10pt,
    ..cs.map(((s, b, t)) => chart(d.spec.chart_style, s, b, t, size: if cs.len() > 2 { chart-size * 0.7 } else { chart-size })),
    ..cs.map(c => text(size: 8pt, c.at(2))))
}
#let charts-row = chart-row((d.lagna.sign, rasi-bodies, L("d1")), (varga("D9").cells.at(0).sign, varga-bodies("D9"), L("d9")))

// the family block (cover and birth details): only the lines the astrologer filled in
#let family = ("father", "mother", "gotra").filter(k => d.spec.at(k) != "").map(k => (strong(L(k)), d.spec.at(k))).flatten()

#let birth-table = {
  let moon = d.planets.at(1)
  // rows in em so Devanagari matras above and below never touch the next row; kept on one page
  block(breakable: false, grid(columns: (auto, 1fr), column-gutter: 12pt, row-gutter: 0.9em,
    strong(L("name")), d.spec.client_name,
    ..family,
    strong(L("born")), d.spec.birth_local,
    strong(L("place")), d.spec.place,
    strong(L("coordinates")), latlon(d.spec.lat, d.spec.lon),
    strong(term("lagna")), rashi(d.lagna.sign) + " " + dms(d.lagna.deg),
    strong(L("moon_sign")), rashi(moon.sign),
    strong(L("birth_star")), nak(moon.nakshatra) + ", " + L("pada") + " " + str(moon.pada),
    strong(L("ayanamsa")), L("aya_" + d.spec.ayanamsa) + " " + dms3(d.ayanamsa_value),
  ))
}

// a section title with the zone the dasha dates are in: "Current periods (IST)"
#let dated(title) = title + " (" + d.dashas.zone + ")"

// is period p the running one at level i (0 maha, 1 antar)? A maha's first antar shares its start, so match by level
#let running(i, p) = d.dashas.current.at(i, default: (start_jd: none)).start_jd == p.start_jd

#let current-dasha = {
  let names = ("maha", "antar")
  // the running chain "Sa–Su", as the app's header
  [#now-tri #strong(d.dashas.current.map(p => gab(p.lord)).join("–")) #now-mark \ ]
  for (i, p) in d.dashas.current.enumerate() [
    #strong(level(names.at(i))): #graha(p.lord) · #L("period").replace("{a}", p.start).replace("{b}", p.end) \
  ]
}

// years as "7 y 10 m 6 d" (months of 1/12 year, days of 1/30 month, truncated), as the app's yearsSpan
#let span-text(years) = {
  let m = years * 12
  let (y, mm) = (calc.floor(years), calc.floor(m) - calc.floor(years) * 12)
  L("span").replace("{y}", str(y)).replace("{m}", str(mm)).replace("{d}", str(calc.floor((m - calc.floor(m)) * 30)))
}

// "Calculation: Lahiri (23°51′11″) · mean node · Vimshottari, Saura year ..." in the report language
#let calc-line = L("calc") + ": " + d.provenance.items.filter(x => x.at(0) in ("ayanamsa", "node", "dasha")).map(x => x.at(2)).join(" · ")

// Hindi yoga texts are drafts: said once above the list; per yoga only when the list mixes drafts and reviewed ones
#let yoga-note = {
  let drafts = d.yogas.filter(y => y.draft).len()
  if drafts > 0 and d.spec.draft_notice { block(text(size: 8pt, fill: luma(100), L("draft_note"))) }
}

#let yoga-flags(y) = {
  let f = ()
  if d.spec.draft_notice and y.draft and d.yogas.any(x => not x.draft) { f.push(L("draft_mark")) }
  if y.english { f.push(L("english_mark")) }
  if y.sensitive { f.push(L("sensitive")) }
  if y.broad { f.push(L("broad")) }
  if not y.primary { f.push(L("secondary")) }
  if not y.classical { f.push(L("non_classical")) }
  if f.len() > 0 { text(size: 8pt, fill: luma(100), " (" + f.join(", ") + ")") }
}

// ---------------------------------------------------------------- the practice (letterhead)
// The report language's name and title (Hindi when given), else the English ones; blank fields never print.
#let sp = d.spec
#let pick(en, hi) = if lang == "hi" and hi != "" { hi } else { en }
#let pname = pick(sp.practice_name, sp.practice_name_hi)
#let ptitle = pick(sp.practice_title, sp.practice_title_hi)
#let joined(..xs) = xs.pos().filter(x => x != "").join(" · ", default: "")
#let has-practice = pname != "" or d.has_logo or d.has_wordmark
#let logo(h) = if d.has_logo { image(read("/logo", encoding: none), height: h) }
#let muted(t) = text(fill: luma(80), t)

// The wordmark (logo with the name in it) at height h, narrowed to the column when wider (aspect kept).
#let wordmark(h) = layout(size => {
  let img = image(read("/wordmark", encoding: none), height: h)
  if measure(img).width > size.width { image(read("/wordmark", encoding: none), width: size.width) } else { img }
})

// First page: logo left; name, title, contact (phone · e-mail · website) and address; then a rule. With a wordmark:
// the wordmark in place of logo and name, the other lines beneath it.
#let letterhead = if has-practice {
  let lines = (
    if d.has_wordmark { wordmark(if small { 16mm } else { 19mm }) }
    else if pname != "" { text(size: if small { 13pt } else { 17pt }, weight: "bold", fill: accent, pname) },
    if ptitle != "" { text(size: if small { 9pt } else { 10.5pt }, ptitle) },
    if joined(sp.practice_phone, sp.practice_email, sp.practice_website) != "" { muted(joined(sp.practice_phone, sp.practice_email, sp.practice_website)) },
    if sp.practice_address != "" { muted(sp.practice_address) },
  ).filter(x => x != none)
  block(width: 100%, above: 0pt, below: 12pt, breakable: false, {
    set par(justify: false)
    let side-logo = d.has_logo and not d.has_wordmark
    grid(columns: if side-logo { (auto, 1fr) } else { (1fr,) }, column-gutter: 12pt, align: horizon,
      ..if side-logo { (logo(if small { 1.3cm } else { 1.7cm }),) },
      stack(spacing: if lang == "en" { 7pt } else { 8pt }, ..lines))
    v(6pt, weak: true)
    line(length: 100%, stroke: 0.8pt + accent)
  })
}

// Last page, when asked: "Prepared by <name>, <title>", the date, the signature image or a line to sign on.
#let prepared = if sp.prepared_by and pname != "" {
  block(breakable: false, width: if small { 5.5cm } else { 7cm }, {
    set par(justify: false)
    if d.has_signature { image(read("/signature", encoding: none), height: 1.2cm) }
    else { v(0.7cm); line(length: 100%, stroke: 0.5pt + luma(60)) }
    v(3pt)
    L("prepared_by").replace("{name}", (pname, ptitle).filter(x => x != "").join(", "))
    linebreak()
    muted(L("generated") + ": " + sp.generated_on)
  })
}

#let setup(title, body) = {
  let fonts = if d.spec.serif or theme == "traditional" { ("Noto Serif", "Noto Serif Devanagari", "Noto Serif Tamil") }
    else { ("Noto Sans", "Noto Sans Devanagari", "Noto Sans Tamil") }
  set document(title: title, author: pname)
  set text(font: fonts, size: if small { 8pt } else { 9.5pt }, lang: lang)
  set par(justify: lang != "ta", leading: if lang == "en" { 0.65em } else { 0.95em }) // Tamil: ragged right (long words, no hyphenation patterns); Indic scripts need taller lines
  let m = if small { 1.2cm } else { 1.8cm }
  set page(paper: d.spec.paper, margin: (top: (if small { 1.6cm } else { 2cm }) + (if theme == "traditional" { 0.6cm } else { 0cm }), bottom: m, x: m),
    // Traditional: a double rule round every page
    background: if theme == "traditional" {
      let inset = m * 0.3
      place(dx: inset, dy: inset, rect(width: 100% - 2 * inset, height: 100% - 2 * inset, stroke: 1.2pt + accent))
      place(dx: inset + 3pt, dy: inset + 3pt, rect(width: 100% - 2 * inset - 6pt, height: 100% - 2 * inset - 6pt, stroke: 0.4pt + accent))
    },
    // the first page carries the letterhead; the others a slim running header: small logo and name, the client
    header: context if here().page() > 1 {
      set text(size: 8pt)
      set par(justify: false)
      grid(columns: (auto, 1fr, auto), column-gutter: 6pt, align: horizon,
        logo(13pt), text(weight: "bold", fill: accent, pname), muted(sp.client_name))
      v(3pt, weak: true)
      line(length: 100%, stroke: 0.5pt + accent)
    },
    // "Name · Title · Phone" (the first page: the report date) and "Page n of N", above the attribution
    footer: context {
      set text(size: 7.5pt, fill: luma(90))
      set par(justify: false)
      let n = counter(page).get().first()
      let who = joined(pname, ptitle, sp.practice_phone)
      stack(spacing: 5pt,
        grid(columns: (1fr, auto), column-gutter: 8pt,
          if n > 1 and who != "" { who } else { L("generated") + ": " + sp.generated_on },
          L("page_of").replace("{n}", str(n)).replace("{N}", str(counter(page).final().first()))),
        text(size: 6.5pt, fill: luma(110), L("attribution")))
    })
  letterhead
  if d.spec.pages.at(0, default: "") != "cover" { // a cover carries the title itself
    if theme == "traditional" { align(center, text(size: 14pt, fill: accent, "ॐ")) }
    align(center, text(size: if small { 13pt } else { 16pt }, weight: "bold", fill: accent, title))
  }
  body
}
