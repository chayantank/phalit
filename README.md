<h1 align="center">Phalit · फलित</h1>

<p align="center">
  <strong>A free, offline Vedic astrology workspace for astrologers, in Hindi and English, with a classical source for every reading.</strong>
</p>

<p align="center">
  <a href="https://github.com/chayantank/phalit/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/chayantank/phalit?label=release"></a>
  <a href="LICENSE"><img alt="Licence: AGPL-3.0-or-later" src="https://img.shields.io/badge/licence-AGPL--3.0--or--later-blue"></a>
  <img alt="Platforms: Windows, macOS, Android" src="https://img.shields.io/badge/platforms-Windows%20%7C%20macOS%20%7C%20Android-informational">
  <a href="https://github.com/chayantank/phalit/actions/workflows/ci.yml"><img alt="Build status" src="https://github.com/chayantank/phalit/actions/workflows/ci.yml/badge.svg"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
    <img src="docs/images/hero.png" width="900" alt="Phalit on a desktop and a phone: the desktop shows a natal chart in North Indian style with the navamsa, the planets table and the Vimshottari dasha periods; the phone shows the chart screen in Hindi.">
  </picture>
</p>

Phalit takes its name from *phalit jyotish* (फलित ज्योतिष), the predictive branch of Indian astrology. It calculates
the chart with the Swiss Ephemeris and shows classical readings, each with its book, chapter and verse. It is for
practising astrologers and students of Jyotish, and everything runs on your own device.

**Quick start:**
1. Download the file for your device from the [releases page](https://github.com/chayantank/phalit/releases).
2. Install it and open it (the [install steps](#download-and-install) explain the warnings for unsigned apps).
3. Answer the short first-run setup, then enter a birth date, time and place to see the chart.

**हिन्दी में:** फलित विंडोज़, मैकओएस और एंड्रॉयड के लिए एक निःशुल्क, ओपन-सोर्स वैदिक ज्योतिष ऐप है। यह कुंडली की गणना
करता है और शास्त्रीय फल दिखाता है, और हर फल के साथ उसका ग्रंथ, अध्याय और श्लोक बताता है। ऐप और उसकी रिपोर्टें हिन्दी
और अंग्रेज़ी दोनों में हैं, और सब कुछ आपके अपने उपकरण पर चलता है।

## Features

- **Two modes:** सामान्य (Basic) for reading your own and your family's charts in plain words, and ज्योतिषी (Astrologer) with every technical view
- **कुंडली समझें:** a page that explains a chart in plain words, with the source of every statement, also as a PDF page
- **Charts** in North, South and East Indian styles, with all sixteen divisional charts
- **Dashas:** Vimshottari to five levels, and fourteen other systems
- **Krishnamurti Paddhati:** cusps, significators, ruling planets and horary
- **Strengths:** Shadbala, bhava bala and Ashtakavarga
- **Transits** with vedha, Sade Sati and the next sign changes
- **Panchang** with end times, horas and inauspicious periods
- **Matchmaking:** Ashtakoota, Dashakoota and Manglik dosha
- **More than 500 yogas and 1,200 readings**, each with its source and verse
- **PDF reports** in Hindi or English, with your practice letterhead
- **Hindi and English** throughout, offline, on Windows, macOS and Android

The [full feature list](docs/FEATURES.md) describes every view, the chart symbols and the first-run setup.

## Screenshots

<p align="center">
  <img src="docs/images/phones.png" width="900" alt="Five Android phone screens: the first-run question in Hindi, Basic user or astrologer; the Basic home screen in Hindi with today's panchang, new chart, my charts, matching and recent charts; the कुंडली समझें page in Hindi explaining the lagna and Moon sign with their sources; the Basic chart screen in Hindi without degrees; and the Astrologer chart screen in English with degrees, vargas and the full bottom bar.">
</p>

<table>
  <tr>
    <td width="50%"><img src="docs/images/kp.png" alt="The KP overview on the desktop: ruling planets, the KP chart, the cusps with their sign, star, sub and sub-sub lords, and the house significators."></td>
    <td width="50%"><img src="docs/images/dasha.png" alt="The dasha view on the desktop: Vimshottari periods expanded to the running sub-period, a timeline of the mahadashas, and the transits alongside."></td>
  </tr>
  <tr>
    <td align="center">Krishnamurti Paddhati</td>
    <td align="center">Dashas and transits</td>
  </tr>
  <tr>
    <td colspan="2"><img src="docs/images/reports.png" alt="Page one of the client brief in Hindi and in English, side by side: a sample practice letterhead, birth details, the birth chart and navamsa, planetary positions and the current dasha."></td>
  </tr>
  <tr>
    <td colspan="2" align="center">PDF reports in Hindi and English</td>
  </tr>
</table>

The screenshots use a made-up sample chart and a made-up practice.

## Download and install

Download the latest version from the [releases page](https://github.com/chayantank/phalit/releases).

| Platform | File |
|---|---|
| Windows 10 or 11 (64-bit) | `phalit-<version>-windows-x64-setup.exe`, a per-user installer |
| macOS 12 or later | `phalit-<version>-macos.zip`, one app for Apple silicon and Intel |
| Android (64-bit ARM) | `phalit-<version>-android-arm64.apk` |
| All | `SHA256SUMS`, the checksums of the files above ([how to check them](docs/FEATURES.md#verify-the-download)) |

The installers are **not code-signed**, so your system warns you the first time. This is expected.

- **Windows:** if SmartScreen shows "Windows protected your PC", select **More info**, then **Run anyway**.
- **macOS:** move the app to **Applications**, then **right-click** it and choose **Open**, twice. If the dialog offers
  only **Done**, open **System Settings → Privacy & Security** and select **Open Anyway**.
- **Android:** Chrome may say "File might be harmful"; this is shown for every app from outside the Play Store, so
  select **Download anyway**. Open the file, allow your browser to **install unknown apps** for this one install,
  and select **Install**. If Play Protect says the app is unrecognised, select **More details**, then
  **Install anyway**.

## Privacy

Phalit makes no network connections: no accounts, analytics, crash reports or update checks. The Android app does
not request the Internet permission, and the macOS app is sandboxed without network access. Your charts and
settings stay in one database file on your device (by default `Documents/Phalit/phalit.db`), with daily backups in
the app's support folder. [Privacy in detail](docs/FEATURES.md#privacy-in-detail) lists every file and folder it uses.

## Disclaimer

Phalit is a tool for astrologers. It gives traditional readings as the classical texts state them, with their
sources, so that a trained astrologer can weigh them. Readings on sensitive subjects are marked and are left out of
client reports unless you include them. Hindi texts are draft translations until they are reviewed.

Nothing in Phalit is medical, legal, financial or psychological advice. Do not use it in place of advice from a
qualified professional.

## Sources

The yogas, readings and tables cite classical texts such as *Brihat Parashara Hora Shastra*, *Phaladeepika*,
*Brihat Jataka*, *Saravali* and *Muhurta Chintamani* by chapter and verse, and modern works such as K. S.
Krishnamurti's *KP Readers* and B. V. Raman's books by page. The readings are original wording written from these
sources, not quotations from any translation. The [list of sources and editions](docs/FEATURES.md#classical-sources)
gives every work and the numbering used.

## Build from source

See [the build guide](BUILDING.md) for the tools you need, how to run the tests and how to build for each platform.

## Contributing

Bug reports, corrections to readings or sources, and code contributions are welcome. See
[the contributing guide](CONTRIBUTING.md) and [the code of conduct](CODE_OF_CONDUCT.md). To report a security
problem privately, follow [the security policy](SECURITY.md). Changes are listed in [the changelog](CHANGELOG.md).

## Licence

Copyright © 2026 Chayan Tank.

Phalit is free software under the [GNU Affero General Public License, version 3 or later](LICENSE). It includes
the Swiss Ephemeris (AGPL-3.0), GeoNames data (CC BY 4.0), the IANA time zone database, Noto fonts (SIL Open Font
License) and Rust crates under their own licences; see [NOTICE](NOTICE) and **Settings → About → Licences**.
