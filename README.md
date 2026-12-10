# Phalit · फलित

Phalit is a free, open-source Vedic astrology workspace for Windows, macOS and Android. Its name comes from
*phalit jyotish* (फलित ज्योतिष), the predictive branch of Indian astrology. Phalit calculates the chart and
shows classical readings, and every reading names its source text and verse. The calculations use the Swiss
Ephemeris, and everything runs on your own device. The app and its reports are available in English and Hindi.

**Quick start:**
1. Download the file for your device from the [releases page](https://github.com/chayantank/phalit/releases).
2. Install it and open it (the [install steps](#download-and-install) explain the warnings for unsigned apps).
3. Answer the short first-run setup, then enter a birth date, time and place to see the chart.

**हिन्दी में:** फलित विंडोज़, मैकओएस और एंड्रॉयड के लिए एक निःशुल्क, ओपन-सोर्स वैदिक ज्योतिष ऐप है। यह कुंडली की गणना
करता है और शास्त्रीय फल दिखाता है, और हर फल के साथ उसका ग्रंथ, अध्याय और श्लोक बताता है। ऐप और उसकी रिपोर्टें हिन्दी
और अंग्रेज़ी दोनों में हैं, और सब कुछ आपके अपने उपकरण पर चलता है।

## Contents

- [Who it is for](#who-it-is-for)
- [Features](#features)
- [Chart symbols](#chart-symbols)
- [Download and install](#download-and-install)
- [First-run setup](#first-run-setup)
- [Privacy](#privacy)
- [Disclaimer](#disclaimer)
- [Classical sources](#classical-sources)
- [Build from source](#build-from-source)
- [Contributing](#contributing)
- [Licence](#licence)

## Who it is for

Phalit is for practising astrologers who prepare charts and reports for clients, and for students of Jyotish
who want to see how a classical rule applies to a chart and where it is written. It assumes you already know the
basics of Vedic astrology. It does not try to teach the subject from scratch.

## Features

All screenshots below use a made-up sample chart and placeholder practice details.

### Natal charts in North, South and East Indian styles

Every chart can be drawn in the North Indian (diamond), South Indian (fixed signs) or East Indian style. You choose
the style in Settings or switch it from the keyboard. The same chart appears in the app, on the phone and in the
PDF reports. Retrograde, exalted, debilitated, combust and vargottama planets are marked with text symbols, not by
colour alone.

![North Indian style: the diamond chart with the lagna at the top, planets with their degrees where there is room, and markers for retrograde, exalted, debilitated, vargottama, own-sign and combust planets.](docs/images/chart-north.png)
![South Indian style: the twelve signs in fixed boxes with planets and degrees.](docs/images/chart-south.png)
![East Indian style: a square chart with diagonal corner houses.](docs/images/chart-east.png)

### Divisional charts (vargas)

Phalit draws all sixteen Shodashavarga charts: D1, D2, D3, D4, D7, D9, D10, D12, D16, D20, D24, D27, D30, D40,
D45 and D60. They appear as a grid, as a table or one at a time with a dignity table. Vimshopaka bala is included,
along with a Bhava Chalit chart. D2, D3 and D60 offer the alternative calculation schemes found in the texts.

![The vargas grid: sixteen small divisional charts labelled with what each is read for, and the navamsa enlarged beside a table of signs, lords and dignities.](docs/images/vargas.png)

### Dashas

Phalit computes Vimshottari dasha down to five levels: maha, antar, pratyantar, sookshma and prana. A timeline
shows the running period. A second system can run alongside Vimshottari, chosen from Ashtottari (two starting
rules), Yogini, Shodashottari, Dwadashottari, Panchottari, Shatabdika, Chaturashiti-sama, Dwisaptati-sama,
Shat-trimsha-sama, Shashtihayani, Kalachakra, Kala, Chakra or Jaimini chara dasha. You can also choose the length
of the dasha year.

![Vimshottari dasha: a table of periods expanded to the running sub-period, a timeline of the mahadashas and a Yogini dasha shown alongside.](docs/images/dasha.png)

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

![The KP overview: ruling planets, the KP chart, a table of cusps with sub lords, house significators and the planets' star, sub and sub-sub lords.](docs/images/kp.png)

![A KP horary chart for number 100, with its cusps, significators and a marriage promise and timing table that cites the KP Reader page by page.](docs/images/kp-horary.png)

### Transits

The transit view shows:
- Gochara from the natal Moon, with vedha and Ashtakavarga points.
- Saturn's position counted from the Moon: Sade Sati, Ashtama Shani and Kantaka Shani.
- The next sign changes of the slow planets.
- A natal chart with the transiting planets drawn inside it.

The **time cursor** is the date and time that the time-based views follow. Move it with the time bar (step by a
time unit, jump to the next sign change or dasha period, or type a date), and the transits, panchang, ruling planets and dasha highlights
all update to that moment.

![The transit view: a natal chart with transiting planets drawn inside it, a gochara table with verdicts and vedha, Saturn's position from the Moon and the next sign changes.](docs/images/transits.png)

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

![The panchang in Hindi: sunrise and moonrise times, the five limbs with their end times, the inauspicious periods and the planetary hours.](docs/images/panchang-hindi.png)

### Ashtakavarga and Shadbala

- **Ashtakavarga:** the planets' own scores (bhinnashtakavarga), the total scores (sarvashtakavarga), both
  reductions (trikona and ekadhipatya shodhana) and pinda.
- **Strengths:** Shadbala with all six components, bhava bala, ishta and kashta phala, and the upagrahas.

![The Ashtakavarga view: the points each planet and the lagna contribute to each sign, the sarvashtakavarga totals with grades, the totals drawn in a chart and the pindas.](docs/images/ashtakavarga.png)

![The Shadbala table: the six strengths of each planet in virupas, the total in rupas, the required minimum from Brihat Parashara Hora Shastra 27.32-33 and whether each planet is strong.](docs/images/shadbala.png)

### Jaimini

- Chara karakas, with a choice of the 7-karaka or 8-karaka scheme.
- Karakamsa.
- Arudha padas A1 to A12 and the upapada.
- Bhava, hora and ghatika lagnas.
- Chara dasha.

![The Jaimini view: the eight chara karakas, the karakamsa, the arudha padas in a chart and a table, the special lagnas, rasi drishti and chara dasha.](docs/images/jaimini.png)

### Matchmaking

Phalit scores the Ashtakoota out of 36 gunas, following Muhurta Chintamani. It shows each koota dosha and whether
the texts cancel it. It also gives the Dashakoota following Kalaprakasika, and Manglik dosha following Brihat Parashara Hora Shastra
80.47, including its relief and cancellation.

Vashya and yoni are scored with the classical tables of Muhurta Chintamani (6.23 and 6.25-26). Many other
programs and printed tables use a different, popular set of vashya and yoni tables, so their totals can differ.
The app and the match report say which tables were used.

![A match: 23 of 36 gunas, the eight kootas with points, the cancelled bhakoot dosha, the Manglik verdict for each partner and the Dashakoota.](docs/images/matchmaking.png)

### Yogas and readings, each with its source

- **Yogas:** more than 500 yogas, and a browser that filters them by book.
- **Readings (phal):** readings for the lagna, the Moon's nakshatra, each planet in its house and sign, the house
  lords, the running dasha and transits.
- **Sources:** every yoga and reading cites the book, chapter and verse it comes from. It also says whether it
  comes from a classical text or a modern author, and whether the encoding covers the whole rule or only part of
  it. Hindi texts are marked as draft translations until they are reviewed.

![The rules panel for Jupiter: each yoga or reading with its condition in plain words, the planets and houses involved and its sources, such as Brihat Parashara Hora Shastra 39.28 or Phaladeepika 6.44.](docs/images/yogas-with-sources.png)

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

![Page one of an English client brief: practice letterhead, birth details, the birth chart and navamsa in North Indian style, planetary positions and the current dasha periods.](docs/images/report-brief-english.png)

![Page one of the same brief in Hindi with East Indian charts.](docs/images/report-brief-hindi-east.png)

![Page one of the English brief with South Indian charts.](docs/images/report-brief-english-south.png)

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

## Download and install

Download the latest version from the [Phalit releases page](https://github.com/chayantank/phalit/releases).
Each release includes:

| Platform | File | Notes |
|---|---|---|
| Windows 10 or 11 (64-bit) | `phalit-<version>-windows-x64-setup.exe` | Installer, per user, no administrator rights needed |
| macOS 12 or later | `phalit-<version>-macos.zip` | The app, zipped; one universal app for both Apple silicon and Intel Macs |
| Android (64-bit ARM) | `phalit-<version>-android-arm64.apk` | Install directly |
| All | `SHA256SUMS` | Checksums of the files above |

The installers are **not code-signed**. Your system will warn you the first time you open them. This is expected
for unsigned software. If you want to be sure the file is the one published here, you can
[check its checksum](#verify-the-download-optional).

### Windows

1. Run `phalit-<version>-windows-x64-setup.exe`.
2. If Microsoft Defender SmartScreen shows "Windows protected your PC", select **More info**, then **Run anyway**.
3. Follow the installer. Phalit installs for your user account only, unless you choose all users.

To uninstall, open **Settings → Apps → Installed apps**, find Phalit and select **Uninstall**.

### macOS

1. Unzip `phalit-<version>-macos.zip` and move the app to your **Applications** folder.
2. The first time, **right-click** (or Control-click) the app and choose **Open**. In the dialog, choose **Open**
   again. After that it opens normally.
3. On recent macOS versions the dialog may offer only **Done**. If so, open **System Settings → Privacy &
   Security**, scroll to the message about Phalit and select **Open Anyway**.

### Android

1. Download `phalit-<version>-android-arm64.apk` on your phone or tablet.
   Chrome may say "File might be harmful" or "This type of file can harm your device". This is shown for every
   app downloaded outside the Play Store. Select **Download anyway**.
2. Open it. If Android asks, allow your browser or file manager to **install unknown apps** for this one
   install. You can turn the permission off again afterwards.
3. Select **Install**.
4. Google Play Protect may say the app is unrecognised ("Unsafe app blocked" or "Send app for a security scan?").
   Select **More details**, then **Install anyway**. You can choose **Don't send** for the scan; the app works
   the same either way.

The APK works on 64-bit ARM devices, which includes almost all phones and tablets from the last several years.

### Verify the download (optional)

This step is optional. It confirms that the file you downloaded is exactly the one published. Download
`SHA256SUMS` from the same release into the same folder as the file, then compare checksums.

- **Windows (PowerShell):** `Get-FileHash .\phalit-<version>-windows-x64-setup.exe -Algorithm SHA256`, then
  check that the hash printed matches the line for that file in `SHA256SUMS`.
- **macOS (Terminal):** `shasum -a 256 -c SHA256SUMS --ignore-missing`, which prints `OK` next to each file it
  checked.

If a checksum does not match, do not open the file.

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

## Privacy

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

## Disclaimer

Phalit is a tool for astrologers. It gives traditional readings as the classical texts state them, with their
sources, so that a trained astrologer can weigh them. Readings on sensitive subjects (such as longevity, death,
widowhood or family loss) are marked as sensitive. They are left out of client reports unless you include them.
Hindi texts are draft translations of the English until they are reviewed.

Nothing in Phalit is medical, legal, financial or psychological advice. Do not use it in place of advice from a
qualified professional.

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

## Build from source

See [the build guide](BUILDING.md) for the tools you need, how to run the tests and how to build the app for each
platform.

## Contributing

Bug reports, corrections to readings or sources, and code contributions are welcome. See
[the contributing guide](CONTRIBUTING.md) and [the code of conduct](CODE_OF_CONDUCT.md). To report a security
problem privately, follow [the security policy](SECURITY.md). Changes between versions are listed in
[the changelog](CHANGELOG.md).

## Licence

Copyright © 2026 Chayan Tank.

Phalit is free software: you can redistribute it and modify it under the terms of the
[GNU Affero General Public License, version 3 or (at your option) any later version](LICENSE).

Phalit includes third-party code, data and fonts under their own licences: the Swiss Ephemeris (AGPL-3.0),
GeoNames place data (CC BY 4.0), the IANA time zone database (public domain), Noto fonts (SIL Open Font License),
Typst and other Rust crates (Apache-2.0, MIT and similar). [The NOTICE file](NOTICE) has a summary. The full
licence texts are in `app/assets/licenses/third_party_notices.txt` and in the app under **Settings → About →
Licences**.
