# API-Analyse v0.1

Referenz: WoW Forever 1.60.1, Build 71542, Interface 16001 (Clientangaben des Nutzers). [Client-Export](https://github.com/Echo3887/WoWAPI/tree/main/Interface/AddOns/Blizzard_APIDocumentationGenerated).

## Befunde
- C_Secrets.CanCompareUnitTokens und ShouldUnitComparisonBeSecret vor UnitIsUnit prüfen. Dokumentiertes unzulässiges Paar: nameplate3/boss1. Unbekannte Identität nicht als verschieden oder gleich behandeln.
- UnitGUID kann secret sein. Keine geheimen Werte als Schlüssel oder für Vergleiche verwenden.
- C_UnitAuras.GetAuraDuration liefert LuaDurationObject, setzt Aura-Zugriff und gültige Instanz voraus. Native Anzeige bevorzugen. HasSecretValues und EvaluateRemainingDuration dokumentiert; Warnungsbindung noch prüfen.
- UNIT_SPELLCAST_SENT liefert Zielname (ConditionalSecret), Cast-GUID und Spell-ID; SUCCEEDED liefert Cast-GUID und Spell-ID. Erfolg ist kein Trefferbeleg. Optionaler geschätzter Timer nur bei erlaubter eindeutiger Zuordnung; als Schätzung markieren, native Daten haben Vorrang. Keine Rekonstruktion geschützter Identitäten.
- GetAuraApplicationDisplayCount liefert formatierten Stapeltext, möglicherweise secret.
- C_Spell.GetSpellCooldownDuration liefert DurationObject; genaue GCD-Abfrage offen.
- Blizzard_AuraContainer ist im Export vorhanden; Implementierung noch nicht vollständig geprüft.

## Freigegebener Umfang
Warlock; target, focus, nameplates, boss1–5 und erreichbare Adds; bestmögliche Duplikaterkennung; eigene DoTs, alle Ränge, Forever-Zauber; native Timer, fehlende DoTs, Stapel, individuelle Warnungen, optional geschätzte Timer; Balken 300 x 20 px, Schrift 11 px, Icons, EllesmereUI-Stil, konfigurierbare Farben/Medien/Skalierung/Gegnerzahl, Vorschau, Boss-Priorität, Zielhervorhebung; Nightfall und GCD. DE/EN, Naowh/ForeverAuras-Kompatibilität, eventbasierte Verarbeitung. Keine Pet-Funktionen, Schadensprognose, Matrix oder klickbare Zielauswahl.

## Offen
Boss-Token und Aura-Zugriff bei Old Gloomlurker und Mist-Forgotten Horror im Kampf; native Container-Bindungen für Stapel, fehlende Auren und Warnungen; Spell-IDs und Ränge; EUI-Medien; Naowh/ForeverAuras; Performance; Entscheidung Aura vs Addon. Keine Implementierung oder Ingame-Tests erfolgt.
