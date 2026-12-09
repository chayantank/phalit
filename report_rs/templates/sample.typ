// Spike sample report: English, Hindi and Tamil with hard conjuncts, a planet table, a South Indian chart.
#set document(title: "Sample Kundli Report", author: "Acharya Demo Jyotish")
#set text(font: ("Noto Serif", "Noto Sans Devanagari", "Noto Sans Tamil"), size: 10.5pt)
#set par(justify: true)
#set page(
  paper: "a4",
  margin: (top: 2.6cm, bottom: 2cm, x: 2cm),
  header: [
    #set text(font: ("Noto Sans", "Noto Sans Devanagari"), size: 9pt)
    #grid(columns: (auto, 1fr, auto), gutter: 8pt, align: horizon,
      circle(radius: 11pt, fill: rgb("#7a1f1f"))[#align(center + horizon, text(fill: white, weight: "bold", size: 12pt)[ॐ])],
      [*Acharya Demo Jyotish* · आचार्य डेमो ज्योतिष \ #text(size: 8pt, fill: gray)[Reg. No. DEMO-0001 · +91 00000 00000 · demo\@example.invalid]],
      text(fill: gray)[Report \#S-001],
    )
    #line(length: 100%, stroke: 0.6pt + rgb("#7a1f1f"))
  ],
  footer: context [#set text(size: 8pt, fill: gray); #h(1fr) Page #counter(page).display() of #counter(page).final().first()],
)

#let hi(body) = text(lang: "hi", body)
#let ta(body) = text(lang: "ta", body)

= Birth Chart Report / जन्म कुण्डली / ஜாதகம்

*Native:* Demo Native · *Born:* 2000-01-01 12:00 UT · 13.0° N, 77.58° E · *Ayanamsa:* KP New (23.766866°)

== English
This sample report checks that Typst, embedded in the Rust core, shapes Indic scripts correctly with only
the bundled Noto fonts. The ascendant is Gemini; the Moon is in Swati nakshatra, pada 4; the current
mahadasha is Saturn, from 2016-08-04 to 2035-08-05.

== हिन्दी
#hi[
आपका लग्न मिथुन है और चन्द्रमा स्वाति नक्षत्र के चतुर्थ चरण में स्थित है। सूर्य धनु राशि में पूर्वाषाढ़ा नक्षत्र में है,
जो धर्म, कर्म और विद्या के क्षेत्र में श्रेष्ठ फल देता है। त्रिकोण भावों का स्वामी बृहस्पति ज्ञान और बुद्धि का कारक है।
शनि की महादशा में परिश्रम, अनुशासन और श्रद्धा से कार्य करें; ब्राह्मण, ऋषि और गुरुजनों का आशीर्वाद लें।
आर्द्रा, कृत्तिका, ज्येष्ठा, उत्तराषाढ़ा तथा श्रवण नक्षत्रों पर विशेष ध्यान दें। ब्रह्म मुहूर्त में ॐ का जप करें।
चिह्न, ह्रदय, हृदय, द्वितीय, द्वादश, स्त्री, क्षत्रिय, यज्ञ, रुद्राक्ष, शृंगार, दुःख, चाँद, पद्म, संक्रान्ति, अङ्क।

*Conjunct test line:* क्ष त्र ज्ञ श्र द्ध ह्म ह्न द्य द्व ष्ट्र र्क र्य र्म र्द्र र्त्स्न्य श्री कि की कु कू कृ कॆ कै को कौ क्षि र्कि मराठी: कार्‍य, र्‍ह
]

== தமிழ்
#ta[
உங்கள் லக்னம் மிதுனம்; சந்திரன் சுவாதி நட்சத்திரத்தில் நான்காம் பாதத்தில் உள்ளார். ஸ்ரீ குரு பகவான் அருளால்
கல்வி, செல்வம், கௌரவம் பெருகும். சனி தசையில் பொறுமையும் உழைப்பும் தேவை. க்ஷேத்திர தரிசனம் செய்து
கொடி ஏற்றி வழிபடுவது நன்மை தரும். சூரியன், செவ்வாய், புதன், சுக்கிரன், ராகு, கேது ஆகிய கிரகங்களின் நிலை
கீழே அட்டவணையில் கொடுக்கப்பட்டுள்ளது.

*Conjunct test line:* ஸ்ரீ க்ஷ க்ஷி கொ கோ கௌ கை கெ கே நொ னை ணை லை ளை டி டீ டு டூ ஜோ ஷ் ஹ் ௐ ௧௨௩
]

#pagebreak()

== Planetary positions / ग्रह स्थिति / கிரக நிலை

#let planets = (
  ("Sun", "सूर्य", "சூரியன்", "Sg 16°36′21″", "Purva Ashadha 1", "Ve / Mo"),
  ("Moon", "चन्द्र", "சந்திரன்", "Li 19°33′38″", "Swati 4", "Ra / Ma"),
  ("Mars", "मंगल", "செவ்வாய்", "Aq 4°12′01″", "Dhanishtha 4", "Ma / Ve"),
  ("Mercury", "बुध", "புதன்", "Sg 8°07′34″", "Mula 3", "Ke / Ju"),
  ("Jupiter", "बृहस्पति", "குரு", "Ar 1°29′24″", "Ashvini 1", "Ke / Ve"),
  ("Venus", "शुक्र", "சுக்கிரன்", "Sc 7°48′10″", "Anuradha 2", "Sa / Ke"),
  ("Saturn (R)", "शनि (व)", "சனி (வ)", "Ar 16°37′57″", "Bharani 1", "Ve / Mo"),
  ("Rahu (R)", "राहु (व)", "ராகு (வ)", "Cn 11°16′39″", "Pushya 3", "Sa / Mo"),
  ("Ketu (R)", "केतु (व)", "கேது (வ)", "Cp 11°16′39″", "Shravana 1", "Mo / Ma"),
)

#table(
  columns: (auto, auto, auto, auto, 1fr, auto),
  stroke: 0.5pt + gray,
  fill: (_, y) => if y == 0 { rgb("#f3e6e6") },
  table.header[*Planet*][*ग्रह*][*கிரகம்*][*Longitude*][*Nakshatra / pada*][*Star / Sub*],
  ..planets.map(((en, h, t, lon, nak, ss)) => (en, hi(h), ta(t), lon, nak, ss)).flatten(),
)

== Rasi chart (South Indian) / राशि चक्र / ராசி கட்டம்

// South Indian layout: fixed signs, clockwise from Pisces at top-left. Cell (row, col) per sign 1..12.
#let cells = (
  (0, 1), (0, 2), (0, 3), (1, 3), (2, 3), (3, 3), (3, 2), (3, 1), (3, 0), (2, 0), (1, 0), (0, 0),
)
#let occupants = (
  "1": ("गु", "श(व)"), "3": ("ल",), "4": ("रा",), "7": ("चं",), "8": ("शु",),
  "9": ("सू", "बु"), "10": ("के",), "11": ("मं",),
)
#let signs = ("मेष", "वृष", "मिथुन", "कर्क", "सिंह", "कन्या", "तुला", "वृश्चिक", "धनु", "मकर", "कुम्भ", "मीन")
#let s = 3.4cm
#align(center, box(width: 4 * s, height: 4 * s, {
  for i in range(12) {
    let (r, c) = cells.at(i)
    place(dx: c * s, dy: r * s, rect(width: s, height: s, stroke: 0.8pt, inset: 4pt)[
      #set text(lang: "hi")
      #text(size: 7pt, fill: gray)[#(i + 1) #signs.at(i)]
      #v(2pt)
      #align(center, text(size: 12pt, weight: "bold", occupants.at(str(i + 1), default: ()).join("  ")))
    ])
  }
  place(dx: s, dy: s, rect(width: 2 * s, height: 2 * s, stroke: 0.8pt)[
    #align(center + horizon)[#text(lang: "hi", size: 13pt, weight: "bold")[राशि] \ #text(size: 9pt)[Demo Native] \ #text(lang: "ta", size: 10pt)[ராசி]]
  ])
  // Lagna marker: diagonal in the ascendant cell (Gemini).
  place(dx: 4 * s - 14pt, dy: 0pt, line(start: (0pt, 0pt), end: (14pt, 14pt), stroke: 0.8pt))
}))

#pagebreak()

== Notes / टिप्पणी / குறிப்புகள்
#hi[
यह रिपोर्ट केवल परीक्षण हेतु है। प्रत्येक पृष्ठ पर आचार्य का नाम, पंजीकरण संख्या और सम्पर्क विवरण शीर्षलेख में छपता है।
संयुक्ताक्षर जैसे क्ष, त्र, ज्ञ, श्र, द्ध और ह्म बिना टूटे दिखने चाहिए; रेफ (र्) अगले अक्षर के ऊपर होना चाहिए, जैसे सूर्य, धर्म, कर्म।
]

#ta[
இந்த அறிக்கை சோதனைக்காக மட்டுமே. ஸ்ரீ, க்ஷ, கொ, கௌ போன்ற எழுத்துகள் சரியாக இணைந்து தோன்ற வேண்டும்;
ொ, ோ, ௌ ஆகிய உயிர்க்குறிகள் மெய்யெழுத்தின் இருபுறமும் சரியான இடத்தில் வர வேண்டும்.
]

English closing paragraph in *bold* and regular weight.
