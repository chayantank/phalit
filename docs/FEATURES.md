# Phalit: full feature list

This page describes everything Phalit does. For a short overview, downloads and install steps, see
[the README](../README.md).

## Contents

- [Features](#features)
- [Chart symbols](#chart-symbols)
- [First-run setup](#first-run-setup)
- [Privacy in detail](#privacy-in-detail)
- [Verify the download](#verify-the-download)
- [Classical sources](#classical-sources)

## Features

### Natal charts in North, South and East Indian styles

Every chart can be drawn in the North Indian (diamond), South Indian (fixed signs) or East Indian style. You choose
the style in Settings or switch it from the keyboard. The same chart appears in the app, on the phone and in the
PDF reports. Retrograde, exalted, debilitated, combust and vargottama planets are marked with text symbols, not by
colour alone.

### Divisional charts (vargas)

Phalit draws all sixteen Shodashavarga charts: D1, D2, D3, D4, D7, D9, D10, D12, D16, D20, D24, D27, D30, D40,
D45 and D60. They appear as a grid, as a table or one at a time with a dignity table. Vimshopaka bala is included,
along with a Bhava Chalit chart. D2, D3 and D60 offer the alternative calculation schemes found in the texts.

### Dashas

Phalit computes Vimshottari dasha down to five levels: maha, antar, pratyantar, sookshma and prana. A timeline
shows the running period. A second system can run alongside Vimshottari, chosen from Ashtottari (two starting
rules), Yogini, Shodashottari, Dwadashottari, Panchottari, Shatabdika, Chaturashiti-sama, Dwisaptati-sama,
Shat-trimsha-sama, Shashtihayani, Kalachakra, Kala, Chakra or Jaimini chara dasha. You can also choose the length
of the dasha year.

### Krishnamurti Paddhati (KP)

- Placidus cusps with sign, star, sub and sub-sub lords.
- Ayanamsa: KP New, KP Old or Lahiri.
- House significators at four levels, strongest first, by house or by planet.
- Ruling planets that follow the time cursor.
- Event promise and timing, with a choice of KP author for each rule. Event timing is **experimental**: it is a
  guide, and its dates are approximate. Events on sensitive subjects (such as danger to life, suicide, abortion or
  a relationship outside marriage) are hidden until you choose to show them.
- Horary charts from a number between 1 and 249, or for the present moment.
- A KP ephemeris.

### Transits

The transit view shows:
- Gochara from the natal Moon, with vedha and Ashtakavarga points.
- Saturn's position counted from the Moon: Sade Sati, Ashtama Shani and Kantaka Shani.
- The next sign changes of the slow planets.
- A natal chart with the transiting planets drawn inside it.

The **time cursor** is the date and time that the time-based views follow. Move it with the time bar (step by a
time unit, jump to the next sign change or dasha period, or type a date), and the transits, panchang, ruling planets and dasha highlights
all update to that moment.

### Panchang

The panchang shows the five limbs with their end times: tithi, vara, nakshatra, yoga and karana. It also shows:
- Sunrise and sunset, under a choice of conventions.
- Moonrise and moonset.
- Rahu kalam, Yamagandam and Gulika kalam.
- The eighths of the day and the night.
- The horas, by one of two methods. **Equal** (the default) divides sunrise to sunset, and sunset to the next
  sunrise, into twelve parts each; this is the convention of printed almanacs, and no classical verse for it was
  found. **Kala hora (by the rising ecliptic)** starts a new hora each time the lagna moves another 15° from the
  Sun, as in *Muhurta Martanda* (vivaha 32). The app names the method above the table and cites its source.
- The lunar month and the samvatsara.

For a natal chart it adds tara bala and chandra bala.

### Ashtakavarga and Shadbala

- **Ashtakavarga:** the planets' own scores (bhinnashtakavarga), the total scores (sarvashtakavarga), both
  reductions (trikona and ekadhipatya shodhana) and pinda.
- **Strengths:** Shadbala with all six components, bhava bala, ishta and kashta phala, and the upagrahas.

### Jaimini

- Chara karakas, with a choice of the 7-karaka or 8-karaka scheme.
- Karakamsa.
- Arudha padas A1 to A12 and the upapada.
- Bhava, hora and ghatika lagnas.
- Chara dasha.

### Matchmaking

Phalit scores the Ashtakoota out of 36 gunas, following Muhurta Chintamani. It shows each koota dosha and whether
the texts cancel it. It also gives the Dashakoota following Kalaprakasika, and Manglik dosha following Brihat Parashara Hora Shastra
80.47, including its relief and cancellation.

Vashya and yoni are scored with the classical tables of Muhurta Chintamani (6.23 and 6.25-26). Many other
programs and printed tables use a different, popular set of vashya and yoni tables, so their totals can differ.
The app and the match report say which tables were used.

### Yogas and readings, each with its source

- **Yogas:** more than 500 yogas, and a browser that filters them by book.
- **Readings (phal):** readings for the lagna, the Moon's nakshatra, each planet in its house and sign, the house
  lords, the running dasha and transits.
- **Sources:** every yoga and reading cites the book, chapter and verse it comes from. It also says whether it
  comes from a classical text or a modern author, and whether the encoding covers the whole rule or only part of
  it. Hindi texts are marked as draft translations until they are reviewed.

### PDF reports in Hindi and English

- **Models:** client brief, full technical report, KP, matchmaking and traditional kundli.
- **Pages:** you choose which of 22 pages to include and in what order, with a live preview.
- **Layout:** A4, Letter or A5 paper; Plain, Traditional or Saffron theme; colour or black and white.
- **Practice details:** your practice name, title, phone and logo print on the reports.
- **Sensitive readings:** left out of client reports unless you tick them in.
- **Draft-translation notice:** the Hindi texts are draft translations. The app always marks them as drafts;
  Hindi reports print the notice only if you turn on **Settings → Your practice → Print draft-translation notice
  on reports** (off by default).
- **Output:** print the report, save it or share it.

### Hindi interface and everyday tools

- **Hindi interface:** the whole app is available in Hindi. Planet and sign names on charts can follow the
  interface language or be set separately.
- **Chart database:** search by name, place, date, tag, folder or notes.
- **Import:** `.jhd` birth files, CSV files and Phalit's own `.kundli.json` files.
- **Export:** your charts as `.kundli.json` or CSV.
- **Backups:** daily safety backups are made automatically.
- **Rectification hints:** these show when the lagna, the navamsa lagna or the dasha would change near the birth
  time.
- **Avakhada chakra.**
- **Place search:** an offline atlas of about 39,000 places, with Hindi names. Search works in Latin or
  Devanagari script.
- **Desktop tools:** a command palette (press Ctrl+K, or ⌘K on a Mac, and type the name of a chart, a view or a
  setting to go straight to it), keyboard shortcuts, and light, dark and high-contrast themes.
- **Phones and tablets:** each has its own layout.

## Chart symbols

Charts mark a planet's state with a small symbol after its name, so that nothing depends on colour alone. A legend
above each chart lists the symbols it uses.

| Symbol | Meaning |
|---|---|
| ℞ | Retrograde (in Hindi charts: व). |
| c | Combust, too close to the Sun (in Hindi charts: अ) |
| ↑ | Exalted |
| ↓ | Debilitated |
| ◦ | Vargottama: in the same sign in the birth chart and the navamsa |
| □ | In its own sign |

The numbers after a planet are its degrees and minutes within the sign, for example 27°24′.

## First-run setup

On first launch, a short setup asks for:
- your language (English or हिन्दी);
- your chart style and theme;
- your default calculation profile;
- your home place;
- where to keep the chart database;
- your practice details.

You can change all of these later in **Settings**.

**Settings → Your practice** holds the details that appear on your reports:

- **Name** and **Title or qualification**, plus a **Name in Hindi** and **Title in Hindi** for Hindi reports
- **Phone / WhatsApp**, **E-mail**, **Website** and **Address or city**
- **Logo mark (square)** and **Logo with name (wide)**. If you add no logo, a monogram is drawn from your initials.
- **Signature**, and the option to end reports with "Prepared by", the date and your signature

The first page of each report has a letterhead with your logo, name, title, contact details and city. Every page
has a footer with your name, title and phone. Phalit comes with all of these fields empty. Nothing prints until
you fill them in.

## Privacy in detail

Phalit was checked for network use and data storage in its source code. Here is what it does:

- **No network connections.** Phalit sends nothing anywhere: no accounts, no analytics, no crash reports and no
  update checks.
  - Place search uses an atlas that ships with the app, so it works offline.
  - The Android release does not request the Internet permission.
  - The macOS release is sandboxed and does not ask for network access.
- **Your charts and settings** are kept in one database file on your device, by default `Phalit/phalit.db` in your
  Documents folder; **Settings → Your data** shows where it is and lets you move it. Your practice logo and
  signature are stored inside this file.
- **Daily backups** of the database (the five most recent) are kept in the app's support folder on your device.
- **An error log** is kept in the same folder in case something goes wrong. Dates and coordinates are removed from
  it, and it is never sent anywhere.
- **The atlas and ephemeris files** are copied to the app's support folder the first time you run Phalit.
- **Sharing and exporting** happen only when you choose them, through your system's own save dialog or share
  sheet.

Default locations (the app identifier is `io.github.chayantank.phalit`):

- **Windows:** database `Documents\Phalit\phalit.db`; support folder `%APPDATA%\io.github.chayantank\Phalit`.
- **macOS:** the app is sandboxed, so both are inside `~/Library/Containers/io.github.chayantank.phalit/Data/`:
  database `Documents/Phalit/phalit.db`; support folder `Library/Application Support/io.github.chayantank.phalit`.
- **Android:** both are in the app's private storage and are removed when you uninstall it.

To remove all data, uninstall the app, then delete the database file and the app's support folder.

## Verify the download

This step is optional. It confirms that the file you downloaded is exactly the one published. Download
`SHA256SUMS` from the same release into the same folder as the file, then compare checksums.

- **Windows (PowerShell):** `Get-FileHash .\phalit-<version>-windows-x64-setup.exe -Algorithm SHA256`, then
  check that the hash printed matches the line for that file in `SHA256SUMS`.
- **macOS (Terminal):** `shasum -a 256 -c SHA256SUMS --ignore-missing`, which prints `OK` next to each file it
  checked.

If a checksum does not match, do not open the file.

## Classical sources

The yogas, readings and reference tables cite these works by chapter and verse, or by page for modern books.
Titles are written out in full in the app and in reports; no abbreviation stands for two works.

### Editions and numbering

- *Brihat Parashara Hora Shastra*: chapter and verse as in R. Santhanam's English translation. Where the
  Sanskrit edition with S. C. Mishra's Hindi commentary numbers a verse differently, the content notes the Mishra
  number as well.
- *Phaladeepika*: chapter and verse as in V. Subrahmanya Sastri's translation.
- *Brihat Jataka*: chapter and verse as in N. Chidambaram Iyer's translation.
- B. V. Raman, *Hindu Predictive Astrology*: chapter and page.
- *Muhurta Chintamani*: chapter and verse, with the *Piyushadhara* commentary of the Nirnaya Sagar edition.

### Classical texts

- *Brihat Parashara Hora Shastra*, attributed to Parashara
- *Phaladeepika*, Mantreswara
- *Brihat Jataka*, Varahamihira
- *Saravali*, Kalyana Varma
- *Brihat Samhita*, Varahamihira
- *Jataka Parijata*, Vaidyanatha Dikshita
- *Laghu Parashari* (*Udu Dasha Pradipa*)
- *Uttara Kalamrita*, Kalidasa
- *Sarvartha Chintamani*, Venkatesha
- *Surya Siddhanta*
- *Muhurta Chintamani*, Rama Daivajna, with the *Piyushadhara* commentary
- *Muhurta Martanda*, Narayana
- *Kalaprakasika*

### Krishnamurti Paddhati

- K. S. Krishnamurti, *KP Readers*, in particular Reader III, *Predictive Stellar Astrology*
- Further KP authors are cited, by book and page, for individual event rules

### Modern works

- B. V. Raman, *Hindu Predictive Astrology* and *A Manual of Hindu Astrology*
- J. N. Adawal, *Encyclopedia of Vedic Astrology: Yogas*. Its readings are marked as a secondary source.
- P. V. R. Narasimha Rao, *Vedic Astrology: An Integrated Approach*
- R. Sewell and S. B. Dikshit, *The Indian Calendar*
- M. Monier-Williams, *A Sanskrit-English Dictionary*, for the spelling of terms

The readings are original wording in plain modern English (with Hindi), written from these sources. They are not
quotations from any translation.
