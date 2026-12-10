import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where the app's source is published (AGPL-3.0 §6: whoever receives the app can get the corresponding source).
/// Release builds pass their tag (`--dart-define=PHALIT_TAG=v1.2.3`) and link to that exact source; other builds
/// link to the repository.
const sourceCodeUrl = _tag == '' ? _repo : '$_repo/tree/$_tag';
const _repo = 'https://github.com/chayantank/phalit';
const _tag = String.fromEnvironment('PHALIT_TAG');

/// Puts the Rust crates', data and fonts' licences (assets/licenses/third_party_notices.txt, written by
/// tools/third_party_notices.py) into LicenseRegistry, so showLicensePage lists them next to the pub packages.
void registerLicences() => LicenseRegistry.addLicense(() async* {
      yield* parseNotices(await rootBundle.loadString('assets/licenses/third_party_notices.txt'));
    });

/// Entries of the notices file: a line "%% a, b" names the packages, the text runs to the next "%% " line.
Stream<LicenseEntry> parseNotices(String text) async* {
  for (final part in text.split(RegExp(r'^%% ', multiLine: true)).skip(1)) {
    final nl = part.indexOf('\n');
    yield LicenseEntryWithLineBreaks(part.substring(0, nl).split(', '), part.substring(nl + 1).trim());
  }
}
