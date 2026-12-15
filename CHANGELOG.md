# Changelog

All notable changes to Phalit are listed here. Versions follow [Semantic Versioning](https://semver.org).

## 1.3.1

### Changed

- **Basic mode:** the client page no longer shows the phone number, WhatsApp, e-mail, the reports sent or "New
  report". The details are kept and appear again in Astrologer mode.
- Citations that name two verses now join them with a semicolon ("19.13; 19.23") instead of an English "and", so they
  read the same in Hindi.

### Fixed

- The desktop KP layout with the South Indian chart no longer fails when a KP house spans two signs.

### Tests

- Snapshot tests of everything the engine computes for twelve invented births, of which readings fire, and of the
  text of every report page: any change in output shows as a diff.
- Journey tests through the app with the real engine, in both modes: first run, a new chart, edit, trash and undo,
  matching, the PDF report, backup and restore, and switching mode and language.
- A smoke test that runs on an Android device or emulator.

## 1.3.0

Basic mode gets its own simple panchang, matching and chart; कुंडली समझें gains more of the chart and a place in
PDF reports.

### Added

- **कुंडली समझें in reports:** the page is now an optional page in the report builder, in Hindi or English, with the
  same selection as the app.
- **कुंडली समझें:** Rahu and Ketu transits under "what is running now"; the date the next Sade Sati begins (or the
  current one ends); the running dasha in plain words in Basic mode; a caution line under the lagna and Manglik when
  the birth time is approximate or the sources conflict; Kemadruma explained from this chart's own houses.
- **Present mode (desktop):** a "मुख्य तथ्य | समझें" toggle shows the page beside the chart.
- **Home (phone):** in Astrologer mode, a समझें button on each recent chart opens it straight on that page.

### Changed

- **Basic mode:**
  - a simple panchang: the running tithi, nakshatra and yoga with their end times, sunrise, sunset and Rahu kaal;
  - simple matching: the score and verdict, the eight kootas, doshas and Manglik, without the technical tables;
  - a plain chart without degrees.
  - The birth form no longer shows the phone and e-mail fields, and the long-press menu has no call, WhatsApp or
    report actions. Saved details are kept and appear again in Astrologer mode.
- **कुंडली समझें:** the dasha card shows one reading per kind, for a shorter page.
- On wide desktop screens, Basic mode's कुंडली समझें column keeps a readable width.

### Fixed

- The public test suite builds without the private screenshot harness.

## 1.2.0

A simpler phone home, two modes for casual readers and astrologers, and a page that explains a chart in plain words.

### Added

- **Two modes:** सामान्य (Basic) for anyone reading their own or their family's kundli, and ज्योतिषी (Astrologer) with
  every technical view. The first run asks which one you are; switch at any time from Settings or the ⋮ menu.
  Existing data and older backups open in ज्योतिषी mode, so nothing changes for current users. Basic hides KP,
  vargas, strengths, ashtakavarga, Jaimini and the technical tables, and keeps the chart, the running dasha,
  readings, matching, panchang and the full report builder.
- **कुंडली समझें (Understand the chart):** a new page in both modes that explains a chart on screen: lagna, Moon
  sign and nakshatra; the running dasha and what comes next; doshas (Manglik by BPHS 80.47, Kemadruma with its
  cancellation, Kala Sarpa marked as a modern belief, Sade Sati and dhaiya) with present or absent and the reason;
  key yogas; the current Saturn and Jupiter transits; and readings by life area. Every statement shows its source.
  Astrologer mode adds the technical detail and links, and a large-text "show to client" view.
- **Home screen (phone):** a simple start for anyone: Make a new chart and My charts, Matching, Today's panchang and
  Ask a question, today's tithi, nakshatra and rahu kaal in one line, and the last three charts viewed. Search by
  name in Hindi or English, or by phone number.
- **Clients:** phone and e-mail fields; long-press a client for call, WhatsApp, new report, edit, pin or trash; a
  client page with birth details, horary questions asked and the reports sent.
- **Sending reports:** send on WhatsApp or by e-mail from the report screen. Each client's last report settings are
  remembered, sends are logged, and the last report can be sent again in one step.
- **Quick intake:** share birth details from WhatsApp or any app to Phalit, or fill the new-chart form from the
  clipboard. Common message formats are understood in English, Hindi and romanised Hindi (sham, subah, raat…); a
  time without morning or evening is flagged for checking. Long-press the app icon for New chart and KP horary.
- **Chart screen (phone):** a compact header; swipe between D1, D9, Chalit and pinned vargas; pinch to zoom; a planet
  strip; all calculation settings behind one chip.
- **KP on the phone:** KP can be the third bottom tab; ruling planets on one line; cusps as cards; horary events as
  one-tap chips with a clear yes / no / conditional answer.
- **Setup:** a shorter first run with language side by side, chart style and theme as swipeable previews, and the
  buttons always at the bottom. The home city is no longer asked during setup; the home screen asks for it when
  today's panchang first needs it.
- **Settings (phone):** grouped into pages: your practice, display, calculation, reports, data and backup, and about.
- A new app icon on every platform, with Android themed-icon support.

### Changed

- Matching has groom and bride slots with a one-tap swap, and shows any standing dosha on the score card, next to
  the points.
- The report screen leads with the client and report type; each report type has a short description.
- Tables on the phone (hora, kala, ashtakoot, KP cusps, transit results) fit the screen without sideways scrolling.
- The dasha "set time" action is in the row menu, uses the period start and can be undone.
- The new-chart form puts mobile under the name, uses the right keyboard for each field and keeps Save at the bottom.
  Times and dates format themselves as they are typed (0545 becomes 05:45).
- The app follows the phone's light or dark theme by default; system bars match the theme.

### Fixed

- Readings no longer predict the sex of a child; such statements now speak of children in general (संतान), with
  their sources unchanged.
- Place names in Hindi for charts saved by earlier versions; horary charts named in the interface language.
- A lone planet in a narrow house keeps its degree; the Chalit tab is no longer clipped.
- Panchang end times show "tomorrow" or the date when they don't end today.
- The undo message after a settings change closes on its own.
- Tapping a house in a divisional chart shows that chart's house.

## 1.0.2

First public release, for Windows, macOS and Android, in English and Hindi.

### Charts and calculations

- Natal charts in North, South and East Indian styles, using the Swiss Ephemeris.
- Ayanamsa: Lahiri, Raman, KP New and KP Old. Mean or true node.
- The sixteen divisional charts (D1 to D60), Vimshopaka bala and the Bhava Chalit chart.
- Vimshottari dasha to five levels, plus a second system alongside it: Ashtottari, Yogini, Shodashottari,
  Dwadashottari, Panchottari, Shatabdika, Chaturashiti-sama, Dwisaptati-sama, Shat-trimsha-sama, Shashtihayani,
  Kalachakra, Kala, Chakra or Jaimini chara dasha.
- Krishnamurti Paddhati:
  - Placidus cusps with sub and sub-sub lords;
  - significators at four levels and ruling planets;
  - event promise and timing;
  - horary from 1 to 249;
  - a KP ephemeris.
- Transits:
  - gochara from the Moon, with vedha and Ashtakavarga points;
  - Saturn's position from the Moon;
  - the next sign changes.
- Panchang:
  - the five limbs with end times;
  - sunrise, sunset, moonrise and moonset;
  - Rahu kalam, Yamagandam and Gulika kalam;
  - horas;
  - tara bala and chandra bala.
- Ashtakavarga with both reductions and pinda. Shadbala, bhava bala, ishta and kashta phala, and the upagrahas.
- Jaimini:
  - chara karakas and karakamsa;
  - arudha padas and the upapada;
  - the special lagnas;
  - chara dasha.
- Matchmaking: Ashtakoota with cancellations, Dashakoota and Manglik dosha.
- Avakhada chakra and birth-time rectification hints.

### Readings

- More than 500 yogas and over 2,000 readings for the lagna, nakshatras, planets in houses and signs, house
  lords, dashas and transits.
- Each yoga and reading cites its classical source by book, chapter and verse.
- Sensitive readings are marked as such. Client reports leave them out unless you include them.

### Reports

- PDF reports in English and Hindi: client brief, full technical, KP, matchmaking and traditional kundli.
- Choice of pages, page order, paper size, theme and colour.
- Your practice name, title, contact details, logo and signature appear on the reports.

### Workspace

- Chart database with search, folders and tags.
- Import from `.jhd` birth files, CSV and `.kundli.json`. Export to `.kundli.json` and CSV.
- Daily automatic backups.
- Offline atlas with Hindi place names, and historical time zones for South Asia.
- Full Hindi interface.
- Command palette and keyboard shortcuts.
- Light, dark and high-contrast themes.
- Layouts for phones and tablets.
