# Changelog

All notable changes to Phalit are listed here. Versions follow [Semantic Versioning](https://semver.org).

## 1.1.1

### Added

- A new app icon on every platform, with Android themed-icon support and icons for the launcher shortcuts.
- Quick intake asks to confirm AM or PM when a message gives a time without morning or evening.

### Fixed

- Times written with romanised Hindi day parts (sham, subah, dopahar, raat and their common spellings) are read with the
  correct AM or PM. Greetings and filler words no longer end up in the name or place.
- The undo message after a settings change closes on its own and only applies to its own chart.
- Panchang end times on the home screen show "tomorrow" or the date when they don't end today.
- Sharing details again while a new-chart form is open replaces that form instead of opening another.
- The report log no longer records a share that was cancelled, and marks sends it cannot confirm.
- Tapping a house in a divisional chart shows that chart's house.
- Display options (text size, theme, language) are grouped in one sheet; the chart menu is shorter.

## 1.1.0

A faster phone experience for daily practice.

### Added

- **Today home screen (phone):** the panchang for your home place (tithi, nakshatra, yoga, karana, sunrise, sunset and
  rahu kaal), client search in Hindi or English, each client's running dasha, and quick actions for horary, matching
  and panchang.
- **Quick intake:** share birth details from WhatsApp or any app to Phalit, or fill the new-chart form from the
  clipboard. Many common message formats are understood, in English and Hindi. Long-press the app icon for New chart
  and KP horary.
- **Sending reports:** client phone and e-mail fields; "Send on WhatsApp" and "Send by e-mail" from the report screen;
  copy the client's number or open their chat. Each client's last report settings are remembered, a log of reports
  sent is kept per client, and the last report can be sent again in one step.
- **Chart screen (phone):** swipe between D1, D9, Chalit and pinned vargas; pinch to zoom the chart; a planet strip
  under the chart; all chart settings behind one chip.
- **KP on the phone:** KP can be the third bottom tab; ruling planets on one line; cusp sub lords as cards.
- **Text size and dark mode** in first-run setup and in the chart menu.

### Fixed

- A lone planet in a narrow house keeps its degree and markers.
- Place names in Hindi for charts saved by earlier versions, where a real Hindi name exists.
- Horary charts are named in the interface language; standalone horary has its own title and returns to the client on
  Back.
- The time bar no longer covers the readings.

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
