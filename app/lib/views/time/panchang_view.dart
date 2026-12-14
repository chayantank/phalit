/// Panchang for the civil date of the time cursor at a place: the five limbs with end times, sunrise
/// and sunset, moonrise and moonset, Rahu kalam, Yamagandam, Gulika kalam, the planetary eighths of day and night, the
/// 24 horas, month and year; with a natal chart, tara bala and chandra bala at the cursor. [PanchangView.simple]
/// (सामान्य): plain lines only, the tithi, nakshatra and yoga running at the cursor with their end times, sunrise,
/// sunset and Rahu kaal.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/time.dart' as rs;
import '../../ui/ui.dart';
import '../slow.dart';
import 'time_common.dart';

class PanchangView extends StatefulWidget {
  const PanchangView({
    super.key,
    required this.lat,
    required this.lon,
    required this.cursor,
    this.tz,
    this.sunrise = 'crc',
    this.month = 'amanta',
    this.karana = 'brihat_samhita',
    this.abhijit = false,
    this.natalJd,
    this.ayanamsa = 'lahiri',
    this.country,
    this.admin1,
    this.place,
    this.simple = false,
  });

  /// सामान्य: the plain lines, without the methods, horas, other kalams or tara and chandra bala.
  final bool simple;

  final double lat, lon;

  /// IANA zone of the place; null shows UT.
  final String? tz;
  final DateTime cursor;

  /// Initial options (sunrise from the profile); the options strip overrides them here.
  final String sunrise, month, karana;
  final bool abhijit;

  /// The natal chart's birth (UT Julian day) for tara and chandra bala; null (the Now chart) leaves them out.
  final double? natalJd;

  /// The chart's ayanamsa (nakshatra, yoga, month, tara bala).
  final String ayanamsa;

  /// The place's country code and state: the regional time rules (old Indian dates).
  final String? country, admin1;

  /// The place's name as the header says it ("भोपाल"): with the date, the first line, so a reading never leaves
  /// in doubt where and for which day it is.
  final String? place;

  @override
  State<PanchangView> createState() => _PanchangViewState();
}

class _PanchangViewState extends State<PanchangView> {
  late String _sunrise = widget.sunrise, _month = widget.month;
  String _hora = 'equal';
  @override
  Widget build(BuildContext context) {
    final w = widget, at = jdOf(widget.cursor), sunrise = _sunrise, month = _month, hora = _hora;
    // off the UI thread, cached by its inputs: it no longer runs again on every rebuild of the workspace
    return Slow<(rs.PanchangView?, Object?)>(
      args: ('panchang', w.lat, w.lon, w.tz, at, sunrise, month, w.karana, w.abhijit, w.natalJd, w.ayanamsa, w.country,
          w.admin1, hora),
      call: () async {
        try {
          return (await rs.panchang(lat: w.lat, lon: w.lon, tz: w.tz, atJd: at, sunrise: sunrise, month: month,
              karana: w.karana, abhijit: w.abhijit, natalJd: w.natalJd, ayanamsa: w.ayanamsa, country: w.country,
              admin1: w.admin1, hora: hora), null);
        } catch (e) {
          return (null, e); // shown under the options, which stay usable
        }
      },
      builder: (r) => _view(context, r.$1, r.$2),
    );
  }

  Widget _view(BuildContext context, rs.PanchangView? p, Object? error) {
    final l = L.of(context);
    final t = Terms.of(context);
    final horaOption = OptionChip(label: l.timeHoraMethod, value: _hora,
        items: {'equal': l.timeHoraEqual, 'kala': l.timeHoraKala}, onChanged: (v) => setState(() => _hora = v));
    final options = Wrap(spacing: Space.m, runSpacing: Space.s, children: [
      OptionChip(label: l.sunrise, value: _sunrise,
          items: {'crc': l.timeSunriseCrc, 'hindu': l.timeSunriseHindu, 'astronomical': l.timeSunriseAstronomical},
          onChanged: (v) => setState(() => _sunrise = v)),
      OptionChip(label: l.timeMonth, value: _month, items: {'amanta': l.timeAmanta, 'purnimanta': l.timePurnimanta},
          onChanged: (v) => setState(() => _month = v)),
    ]);
    final pad = scrollPad(context);
    if (p == null) {
      return ListView(padding: pad, children: [if (!widget.simple) ...[options, horaOption], ErrorState(error ?? '')]);
    }
    // "06:30", or the full date and time when it falls on another civil day
    String at(rs.Moment m) => ymd(m) == dmy(DateTime.parse(p.date)) ? hm(m) : ymdhm(m);
    final day = PanelFrame(
      title: '${dmy(DateTime.parse(p.date))}, ${fromEn(t, G.vara, p.vara)}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KeyValueList([
          (l.sunrise, at(p.sunrise)),
          (l.sunset, at(p.sunset)),
          (l.timeNextSunrise, at(p.nextSunrise)),
          (l.timeMoonrise, p.moonrise == null ? l.timeNoneThatDay : at(p.moonrise!)),
          (l.timeMoonset, p.moonset == null ? l.timeNoneThatDay : at(p.moonset!)),
          (l.timeVara, l.timeVaraValue(fromEn(t, G.vara, p.vara), t.planet(p.varaLord))),
          (l.timeMonth, '${t.name(G.masa, p.month)}${p.adhika ? ' (${l.timeAdhika})' : ''}, '
              '${_month == 'amanta' ? l.timeAmanta : l.timePurnimanta}'),
          (l.timeSamvatsara, l.timeSamvatsaraValue(t.name(G.samvatsara, p.samvatsara), '${p.saka}')),
          (l.timeZone, zoneAbbr(p.zone)),
          if (p.tara case final b?)
            (l.timeTaraBala, l.timeTaraValue(l.timeTaraName(b.name), '${b.tara}', '${b.round}', l.timeBalaVerdict(b.verdict))),
          if (p.chandra case final b?)
            (l.timeChandraBala, l.timeChandraValue('${b.house}', l.timeBalaVerdict(b.good ? 'good' : 'bad'))),
        ]),
        if (p.tara != null) ...[
          const SizedBox(height: Space.s),
          Text(l.timeBalaNote, style: Theme.of(context).textTheme.labelSmall),
        ],
        const SizedBox(height: Space.s),
        Text(l.timeDayNote, style: Theme.of(context).textTheme.labelSmall),
        // the calculation methods after the results they change (they led the page and pushed the five limbs down)
        const SizedBox(height: Space.m),
        options,
      ]),
    );
    final cursorJd = jdOf(widget.cursor);
    // the running limb (the first not ended at the cursor): on the "now" background, in bold, and "now" in words
    // where the limb's column is free (a word in the name column would widen the table past a phone's width)
    List<DenseRow> limb(String label, List<rs.Limb> v, String Function(int i) name) {
      final cur = v.indexWhere((x) => cursorJd < x.end.jd);
      return [
        for (var i = 0; i < v.length; i++)
          DenseRow([i == 0 ? label : (i == cur ? const NowMark() : ''), name(i), at(v[i].end)],
              now: i == cur, strong: i == cur,
              semanticLabel: '$label: ${name(i)} – ${at(v[i].end)}${i == cur ? ', ${l.now.toLowerCase()}' : ''}'),
      ];
    }
    final limbs = PanelFrame(
      title: l.timeLimbs,
      padding: EdgeInsets.zero,
      child: DenseTable(
        columns: [Col(l.timeLimb), Col(l.name), Col(l.timeUntil, numeric: true)],
        rows: [
          ...limb(l.timeTithi, p.tithi, (i) => '${t.tithi(p.tithi[i].number)}, ${fromEn(t, G.paksha, p.paksha[i])}'),
          ...limb(l.nakshatra, p.nakshatra, (i) => fromEn(t, G.nakshatra, p.nakshatra[i].name)),
          ...limb(l.yoga, p.yoga, (i) => fromEn(t, G.yoga, p.yoga[i].name)),
          ...limb(l.karana, p.karana, (i) => fromEn(t, G.karana, p.karana[i].name)),
        ],
      ),
    );
    String kala(String id) => switch (id) {
          'rahu_kalam' => l.timeRahuKalam, 'yamagandam' => l.timeYamagandam, 'gulika_kalam' => l.timeGulikaKalam,
          'abhijit' => l.timeAbhijit, _ => id,
        };
    bool running(rs.Moment a, rs.Moment b) => a.jd <= cursorJd && cursorJd < b.jd;
    // start–end in one column (a phone shows every column, nothing scrolls sideways); the running one marked "now"
    String span(rs.Moment a, rs.Moment b) => '${at(a)}–${at(b)}';
    final spanHead = '${l.timeStart}–${l.timeEnd}';
    final kalas = PanelFrame(
      title: l.timeKalas,
      padding: EdgeInsets.zero,
      child: DenseTable(
        columns: [Col(l.name), Col(spanHead, numeric: true)],
        rows: [
          for (final k in p.kalas)
            DenseRow([kala(k.id), span(k.start, k.end)],
                now: running(k.start, k.end), strong: running(k.start, k.end),
                semanticLabel: '${kala(k.id)}: ${at(k.start)} – ${at(k.end)}${running(k.start, k.end) ? ', ${l.now.toLowerCase()}' : ''}'),
        ],
      ),
    );
    // the lords in their colours; widget cells need a fixed width
    double names(String header) => cellWidth(context,
        [for (final e in [...p.dayEighths, ...p.nightEighths, ...p.horas]) t.planet(e.id)], header);
    // narrow: the day's eighths, then the night's, each lord · start–end
    List<DenseRow> eighthRows(List<rs.DayPart> v) => [
          for (final e in v)
            DenseRow([PlanetCell(e.id, full: true), span(e.start, e.end)],
                now: running(e.start, e.end), strong: running(e.start, e.end),
                semanticLabel: '${t.planet(e.id)}, ${at(e.start)} – ${at(e.end)}${running(e.start, e.end) ? ', ${l.now.toLowerCase()}' : ''}'),
        ];
    // the day's and the night's tables share their column widths, so both halves line up
    Widget eighthsNarrow() {
      final lord = math.max(names(l.timeDay), names(l.timeNight));
      final when = cellWidth(context, [for (final e in [...p.dayEighths, ...p.nightEighths]) span(e.start, e.end)], spanHead);
      return PanelFrame(
        title: l.timeEighths,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DenseTable(columns: [Col(l.timeDay, width: lord), Col(spanHead, numeric: true, width: when)],
              rows: eighthRows(p.dayEighths)),
          DenseTable(columns: [Col(l.timeNight, width: lord), Col(spanHead, numeric: true, width: when)],
              rows: eighthRows(p.nightEighths)),
        ]),
      );
    }
    final eighths = PanelFrame(
      title: l.timeEighths,
      padding: EdgeInsets.zero,
      child: DenseTable(
        columns: [
          const Col('#', numeric: true), Col(l.timeDay, width: names(l.timeDay)), Col(l.timeStart, numeric: true),
          Col(l.timeEnd, numeric: true), Col(l.timeNight, width: names(l.timeNight)), Col(l.timeStart, numeric: true),
          Col(l.timeEnd, numeric: true),
        ],
        rows: [
          for (var i = 0; i < p.dayEighths.length; i++)
            DenseRow([
              '${i + 1}',
              PlanetCell(p.dayEighths[i].id, full: true), at(p.dayEighths[i].start), at(p.dayEighths[i].end),
              if (i < p.nightEighths.length) ...[
                PlanetCell(p.nightEighths[i].id, full: true), at(p.nightEighths[i].start), at(p.nightEighths[i].end),
              ],
            ]),
        ],
      ),
    );
    final horas = PanelFrame(
      title: l.timeHoras,
      actions: [horaOption],
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(Space.s),
          child: Text(_hora == 'equal' ? l.timeHoraEqualNote : l.timeHoraKalaNote,
              style: Theme.of(context).textTheme.labelSmall),
        ),
        DenseTable(
          columns: [Col(l.timeHoraLord, width: names(l.timeHoraLord)), Col(spanHead, numeric: true)],
          // opened with the running hora in view
          reveal: () {
            final i = p.horas.indexWhere((h) => running(h.start, h.end));
            return i < 0 ? null : i;
          }(),
          rows: [
            for (final (i, h) in p.horas.indexed)
              DenseRow([PlanetCell(h.id, full: true), span(h.start, h.end)],
                  now: running(h.start, h.end), strong: running(h.start, h.end),
                  semanticLabel: '${i + 1}: ${t.planet(h.id)}, ${at(h.start)} – ${at(h.end)}'
                      '${running(h.start, h.end) ? ', ${l.now.toLowerCase()}' : ''}'),
          ],
        ),
      ]),
    );
    const gap = SizedBox(width: Space.m, height: Space.m);
    final tt = Theme.of(context).textTheme;
    // where and when, first: "📍 भोपाल · 10-12-2026, बुधवार"
    final where = Semantics(
      header: true,
      child: Row(key: const ValueKey('panchangFor'), children: [
        Icon(Icons.place_outlined, size: 20, color: context.tokens.accent),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(
            [?widget.place, '${dmy(DateTime.parse(p.date))}, ${fromEn(t, G.vara, p.vara)}'].join(' · '),
            style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ]),
    );
    if (widget.simple) {
      // the limb running at the cursor, "चतुर्दशी, कृष्ण पक्ष · 04:13 तक"
      String running(List<rs.Limb> v, String Function(int i) name) {
        final i = v.indexWhere((x) => cursorJd < x.end.jd);
        final k = i < 0 ? v.length - 1 : i;
        return '${name(k)} · ${l.bscUntil(at(v[k].end))}';
      }
      final rahu = p.kalas.where((k) => k.id == 'rahu_kalam').firstOrNull;
      return ListView(padding: pad, children: [
        where,
        gap,
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: PanelFrame(
              key: const ValueKey('panchangSimple'),
              title: l.panchang,
              child: KeyValueList([
                (l.timeTithi, running(p.tithi, (i) => '${t.tithi(p.tithi[i].number)}, ${fromEn(t, G.paksha, p.paksha[i])}')),
                (l.nakshatra, running(p.nakshatra, (i) => fromEn(t, G.nakshatra, p.nakshatra[i].name))),
                (l.yoga, running(p.yoga, (i) => fromEn(t, G.yoga, p.yoga[i].name))),
                (l.sunrise, at(p.sunrise)),
                (l.sunset, at(p.sunset)),
                if (rahu != null) (l.timeRahuKalam, span(rahu.start, rahu.end)),
              ]),
            ),
          ),
        ),
      ]);
    }
    return LayoutBuilder(
      builder: (context, box) => ListView(padding: pad, children: [
        where,
        gap,
        if (box.maxWidth >= 900)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [day, gap, limbs])),
            gap,
            Expanded(child: Column(children: [kalas, gap, eighths, gap, horas])),
          ])
        // a phone: the five limbs first, then the inauspicious times and horas (the running ones marked), the day's
        // facts and the methods last
        else ...[limbs, gap, kalas, gap, horas, gap, eighthsNarrow(), gap, day],
      ]),
    );
  }
}
