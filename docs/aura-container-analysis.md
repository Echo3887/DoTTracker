# AuraContainer-Analyse und Anforderungen v0.5

Build 71542. Ergänzt docs/api-analysis.md.

## Anforderungen
- Geschätzte Timer orange (#FF9E35, vorgeschlagener Standard), alternativ rot, konfigurierbar; optionales ~ als Zusatzkennzeichnung.
- GCD separat ein-/ausschaltbar.
- Raid-Praxistests erst beim nächsten Raid. Keine Implementierung vor Abschluss der Prüfung.

## Quellcodebefunde
[Blizzard_AuraContainer](https://github.com/Echo3887/WoWAPI/tree/main/Interface/AddOns/Blizzard_AuraContainer)
- CustomAuraButton: SetDurationBar, SetDurationText, SetApplicationCount, SetIcon, SetSpellName vorhanden. Native StatusBar:SetTimerDuration wird intern verwendet. Text, Alpha, VertexColor und BarValue können geschützte Aspekte sein; nicht auslesen.
- CustomAuraContainer: AddAuraSlot erzeugt einen festen Frame, registriert Filter und CandidateFilters. Kandidat für feste DoT-Zeilen statt AddAuraGroup. SetUnit akzeptiert einen String, aktualisiert Registrierungen und Auren; Boss-Zugriff im Raid nicht garantiert.
- ApplyVisibility setzt native Sichtbarkeit anhand Aura-Zuweisung mit secretwrap. Statischer Hintergrund unter Aura-Frame ist ein möglicher Ansatz; fehlende Aura nicht mit fehlendem Zugriff gleichsetzen. Kein Auslesen geschützter Sichtbarkeit.
- SetApplicationCount bindet FontString nativ.
- AddPandemicRegion unterstützt spieldefinierte Erneuerungsfenster, nicht automatisch frei wählbare Schwellen.
- DurationTextBindingObjectAPI.SetTextColorCurve und CustomAuraButtonDurationTextOptions.binding/textColor dokumentiert. Kandidat für individuelle Warnschwellen; Property/Curve-Konfiguration und Verhalten noch prüfen.

## Offen
Boss-/Add-Token, Aura-Zugriff und Duplikate im Raid; feste Slots und Hintergrund im Client testen; native Warnkurve konfigurieren; EllesmereUI/Naowh/ForeverAuras und Spell-Ränge abgleichen. Keine Ingame-Tests oder Addon-Implementierung erfolgt.
