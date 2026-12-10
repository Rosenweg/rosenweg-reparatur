// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:rosenweg_basis/rosenweg_basis.dart';

/// Angaben der App fuer rosenweg_basis.
///
/// kennung = applicationId (Android) = Bundle-ID (iOS/macOS) = GTK-ID (Linux)
/// = Schema des Ruecksprungs (ch.rosenweg4303.reparatur:/anmeldung, in Authentik
/// bei rosenweg-apps eintragen) = Paket im App-Katalog (/apps, Updater).
const appAngaben = RosenwegApp(
  kennung: 'ch.rosenweg4303.reparatur',
  name: 'Rosenweg Reparatur',
  ordner: 'rosenweg-reparatur',
  beschreibung: 'Schäden melden mit Foto, eigene Meldungen verfolgen, Meldungen der STWEG ansehen und bearbeiten.',
  quelle: 'https://github.com/Rosenweg/rosenweg-reparatur',
  logo: AssetImage('assets/logo/rosenweg-reparatur-512.png'),
  // Farbe des Anmeldeschirms wie der Logo-Grund (assets/logo/erzeugen.sh GRUPPE);
  // neue-app.sh setzt sie aus werkzeug/logo/flutter-apps.txt
  gruppe: RosenwegGruppe.bewohner,
  // Farbe nach freigeschalteter Funktion (rosenweg-basis docs/gruppenfarbe.md): Ausschuss und Verwaltung (Seitenrecht reklamationen) bearbeiten Meldungen ihrer STWEG; Technik/Praesident alles
  farbGruppen: {RosenwegGruppe.verwaltung},
  farbRechte: {'reklamationen'},
);

/// Zaehlt Meldungen (FCM oder eigene Verbindung), solange die App offen ist:
/// die Ansicht laedt dann neu (main.dart `RosenwegPush(beiNachricht: ...)`).
/// Die Vorfuehrung (`--dart-define=RW_ATTRAPPE=1` oder „Vorführung ansehen“
/// im Play-Build) steht in main.dart (`RosenwegVorfuehrung`).
final neueDaten = ValueNotifier<int>(0);

/// Laeuft gerade die Vorfuehrung (Play-Build „Vorführung ansehen“ oder
/// RW_ATTRAPPE=1)? Dann nichts Echtes: nichts beim System an- oder abmelden,
/// keine Erinnerungen planen, Einstellungen nur im Speicher.
bool get vorfuehrungLaeuft => rosenwegAttrappeSchalter || RosenwegVorfuehrung.laeuft.value;
