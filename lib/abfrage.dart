// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:rosenweg_basis/rosenweg_basis.dart';

import 'daten.dart';
import 'reparatur_api.dart';

/// Abfrage fuer Benachrichtigungen (ohne Push, ohne ntfy): Android etwa alle
/// 15 Minuten im Hintergrund, iOS wann iOS will, am Computer alle 5 Minuten,
/// solange die App laeuft.
///
///  * Statuswechsel bei den eigenen Meldungen → "Ihre Meldung #41 ist
///    jetzt erledigt" (antippen = Bereich "Meine")
///  * Wer bearbeiten darf: Meldungen, die neu **Ihnen** zugewiesen sind
///    (wie die WhatsApp-Nachricht der API an zugewiesene Technik-Mitglieder)
///    → antippen = Bereich "Bearbeiten"
///
/// Beim allerersten Lauf merkt sie sich nur den Stand (sonst kaeme fuer
/// jede alte Meldung eine Benachrichtigung).
///
/// Was nicht mehr gilt, verschwindet still aus den Benachrichtigungen
/// ([AktiveMeldungen]; Entscheid Stefan 27.12.2026). Erledigt oder
/// nicht mehr Ihnen zugewiesen = „Ihnen zugewiesen“ weg; der Statuswechsel der
/// eigenen Meldung bleibt, solange es die Meldung gibt.
Future<void> reparaturAbfrage(HintergrundKontext k) async {
  final api = ReparaturApi(k.sitzung);
  final meine = await api.meine();
  final eigene = k.meldungen('meine');
  // Der Server liefert hoechstens 100: eine gekuerzte Liste raeumt nichts ab
  if (meine.length < 100) await eigene.abgleichen([for (final m in meine) 'meldung-${m.id}']);
  // vorher gemerkter Stand: eine eben selbst gemeldete (neu und offen) ist keine Neuigkeit
  final vorher = await k.speicher.lesen('neuigkeiten:meine');
  final bekannt = vorher is Map ? vorher.keys.map((x) => '$x').toSet() : const <String>{};
  final geaendert = await Neuigkeiten(
    k.speicher,
    'meine',
  ).vergleichen({for (final m in meine) '${m.id}': m.status.wert});
  for (final m in meine) {
    if (!geaendert.contains('${m.id}')) continue;
    if (!bekannt.contains('${m.id}') && m.status == Status.offen) continue;
    await eigene.zeigen(
      schluessel: 'meldung-${m.id}',
      titel: 'Meldung #${m.id}: ${m.status.text}',
      text: m.beschreibung.length > 120 ? '${m.beschreibung.substring(0, 117)}…' : m.beschreibung,
      ziel: 'meine/${m.id}',
    );
  }

  final r = await k.sitzung.rechte.laden();
  final ich = r.name;
  final zugewiesen = k.meldungen('zugewiesen');
  if (!r.darf('reklamationen')) return zugewiesen.abgleichen(const []);
  if (ich == null || ich.isEmpty) return;
  final aktiv = await api.bearbeiten('aktiv');
  // Der Server liefert hoechstens 500: eine gekuerzte Liste raeumt nichts ab
  if (aktiv.length < 500) {
    await zugewiesen.abgleichen([
      for (final m in aktiv)
        if (m.zugewiesenAn == ich) 'zugewiesen-${m.id}',
    ]);
  }
  // Stand je Meldung: wem sie zugewiesen ist; neu = jetzt mir, vorher nicht
  final zuMir = await Neuigkeiten(k.speicher, 'zugewiesen').vergleichen({
    for (final m in aktiv)
      if (m.zugewiesenAn == ich) '${m.id}': 'ich',
  });
  for (final m in aktiv) {
    if (!zuMir.contains('${m.id}')) continue;
    await zugewiesen.zeigen(
      schluessel: 'zugewiesen-${m.id}',
      titel: 'Ihnen zugewiesen: Meldung #${m.id}',
      text: '${m.kat.text}${m.stweg != null ? ' · ${stwegText(m.stweg)}' : ''}: ${m.beschreibung}',
      ziel: 'bearbeiten/${m.id}',
    );
  }
}
