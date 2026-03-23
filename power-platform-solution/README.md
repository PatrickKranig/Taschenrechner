# Power Platform Solution: Connection Reference Health Check

Diese Vorlage beschreibt eine **Microsoft Power Platform Solution** mit einem zentralen Cloud Flow, der für alle Cloud Flows in einer Umgebung prüft,

1. welche **Connection References** genutzt werden,
2. ob die zugehörigen Verbindungen in der Umgebung gültig sind,
3. ob es im jeweiligen Flow Hinweise auf **"Neu verbinden" / Fehlerzustände** gibt,
4. und wo konkreter Handlungsbedarf besteht.

## Zielbild

Die Solution enthält folgende Komponenten:

- **Cloud Flow** `pp-ConnectionReferenceHealthCheck` (geplanter Lauf, z. B. täglich).
- **Custom Table** `pp_flowconnectionhealth` für Ergebnis-Logging.
- Optional: **Benachrichtigungs-Flow** (Teams/Email), wenn Fehler gefunden werden.

## Voraussetzungen

- Power Platform Environment mit Dataverse.
- Servicekonto mit Rechten auf Flows/Connections (Environment Admin empfohlen).
- Verwendete Connectoren im Hauptflow:
  - Dataverse
  - Power Automate Management (Admin)
  - Office 365 Outlook oder Microsoft Teams (optional für Alarmierung)

## Dataverse Tabelle (Logging)

Erstelle die Tabelle `pp_flowconnectionhealth` mit mindestens folgenden Spalten:

- `pp_name` (Text, Primärname) – z. B. `FlowName | ConnectionReferenceName`.
- `pp_flowid` (Text)
- `pp_flowname` (Text)
- `pp_connectionreferenceid` (Text)
- `pp_connectionreferencename` (Text)
- `pp_connectorlogicalname` (Text)
- `pp_connectionid` (Text)
- `pp_connectionstatus` (Choice/Text; z. B. `Connected`, `Error`, `Unknown`)
- `pp_flowstate` (Text; z. B. `Started`, `Suspended`)
- `pp_actionrequired` (Ja/Nein)
- `pp_actionreason` (Mehrzeiliger Text)
- `pp_checkedat` (Datum/Uhrzeit)

## Logik des Cloud Flows

### 1) Trigger

- **Recurrence**: täglich (z. B. 06:00 UTC).

### 2) Flows in der Umgebung lesen

- Action: `List Flows as Admin` (Power Automate Management).
- Scope: Ziel-Environment-ID.

### 3) Für jeden Flow Details lesen

- `Apply to each` über alle Flows.
- Action: `Get Flow as Admin`.
- Relevante Felder:
  - `properties.connectionReferences`
  - `properties.state`
  - `properties.displayName`

### 4) Connection References extrahieren

- Wenn `connectionReferences` leer: Flow überspringen.
- Sonst: über jedes Element iterieren und folgende Werte lesen:
  - Connection Reference ID/Name
  - Connector Name (API)
  - Verknüpfte Connection ID (falls vorhanden)

### 5) Gegen Umgebungs-Verbindungen prüfen

- Action: `List Connections as Admin`.
- Vergleich:
  - Gibt es die Connection ID in der Umgebung?
  - Ist der Status nutzbar (`Connected`/kein Fehler)?
- Falls keine ID vorhanden oder Status fehlerhaft:
  - `pp_actionrequired = true`
  - `pp_actionreason = "Connection fehlt oder ist ungültig"`

### 6) Flow-Health / Reconnect-Indizien prüfen

- Prüfe zusätzliche Hinweise:
  - Flow `state` ungleich `Started`
  - Fehlerindikatoren aus Flow-Metadaten (wenn verfügbar)
- Bei Auffälligkeit:
  - `pp_actionrequired = true`
  - `pp_actionreason` ergänzen, z. B. `"Flow nicht gestartet oder Connector-Fehler"`

### 7) Ergebnis protokollieren

- Pro Flow + Connection Reference einen Dataverse-Eintrag erstellen/aktualisieren.
- Optional: nur bei `pp_actionrequired = true` schreiben (reduziert Datenmenge).

### 8) Sammelbenachrichtigung

- Wenn Treffer mit `pp_actionrequired = true` > 0:
  - Sende Teams/Email mit Tabelle der betroffenen Flows + Ursache.

## Beispiel-Auswertung (Handlungsbedarf)

Ein Datensatz gilt als kritisch, wenn mindestens eines zutrifft:

- Connection ID fehlt.
- Connection in der Umgebung nicht gefunden.
- Connectionstatus ist `Error`, `Invalid`, `NotConnected` o. ä.
- Flow ist nicht `Started`.

## Deployment mit Power Platform CLI (pac)

> Hinweis: Das eigentliche Cloud-Flow-Design erfolgt in Power Automate. Mit den Befehlen unten erstellst du den Solution-Rahmen und kannst danach Komponenten hinzufügen.

```bash
pac auth create --name default
pac solution init --publisher-name "Contoso" --publisher-prefix "ct" --outputDirectory ./pp-connection-health
cd ./pp-connection-health
pac solution add-reference --path ../Taschenrechner/Taschenrechner.csproj
```

Für produktive Nutzung statt Projekt-Referenz die echten Power-Platform-Komponenten (Flows, Tabelle, Umgebungsvariablen) in die Solution aufnehmen und exportieren.

## Empfohlene Umgebungsvariablen

- `TargetEnvironmentId`
- `AlertMailTo`
- `OnlyActionRequired` (true/false)
- `RunMode` (`DryRun` / `WriteResults`)

## Nächste Schritte

1. Tabelle in Dataverse anlegen.
2. Cloud Flow gemäß Logik aufbauen.
3. Servicekonto-Rechte validieren.
4. Testlauf in DEV durchführen.
5. Benachrichtigung und Governance in TEST/PROD aktivieren.
