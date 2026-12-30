[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | **Deutsch** | [Français](README.fr.md) | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> Dieses Dokument ist eine Übersetzung des englischen README. Bei Abweichungen gilt die englische Fassung.

# Scopewall-Prüfung für öffentliche Repositories

Dieses Repository enthält die wiederverwendbaren GitHub-Actions-Workflows, die die Anwendung eines öffentlichen Repositorys kostenlos mit [Scopewall](https://github.com/wardhaven) prüfen. Scopewall hält jeden Sicherheitstest als Code in Ihrem Repository: `scopewall.yaml` legt fest, wie sich jeder Endpunkt verhalten muss, und der Workflow prüft das bei jedem Pull Request mit echten HTTP-Anfragen gegen Ihre laufende Anwendung.

Dieses Repository enthält nur Workflow-Dateien und dieses README. Scopewall selbst ist proprietäre Software der CloudBCP Inc. und Teil der Sicherheitssuite Wardhaven.

## Verwendung

1. Schreiben Sie `scopewall.yaml` mit `sw init` und prüfen Sie sie mit `sw lint` (beide in der kostenlosen CLI).
2. Führen Sie `sw init --ci` aus. Es schreibt zwei kurze Workflow-Dateien: `.github/workflows/scopewall.yml` und `.github/workflows/scopewall-report.yml`.
3. Pushen Sie in Ihr öffentliches Repository. Jeder Pull Request und jeder Push auf `main` wird geprüft.

Die erste Datei ruft die Prüfung so auf:

```yaml
jobs:
  scopewall:
    permissions:
      contents: read
      id-token: write
      pull-requests: write
      security-events: write
    uses: wardhaven/scopewall-action/.github/workflows/check.yml@v0
    with:
      spec: scopewall.yaml
      dockerfile: Dockerfile
      port: 8080
```

Rufen Sie immer ein Tag auf (`@v0` oder `@v0.1.0-alpha.1`); ein Branch oder ein Commit-SHA wird abgelehnt.

## Eingaben

| Eingabe | Standard | Bedeutung |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | Pfad der Spezifikationsdatei. |
| `dockerfile` | `Dockerfile` | Pfad des Dockerfiles, das Ihre Anwendung baut. |
| `context` | `.` | Docker-Build-Kontext. |
| `port` | `8080` | Port, auf dem Ihre Anwendung in ihrem Container lauscht. |
| `health_path` | `/` | Pfad, der antwortet, sobald die Anwendung bereit ist. |
| `safety` | `safe` | Höchste auszuführende Sicherheitsstufe: `safe`, `intrusive` oder `destructive`. |

Alle Pfade sind relativ zum Wurzelverzeichnis des Repositorys. Keine anderen Eingaben, Schritte, Umgebungsvariablen oder Secrets können übergeben werden.

## Funktionsweise

- Die Anwendung wird nur aus Ihrem Dockerfile gebaut, ohne Build-Argumente und ohne Secrets.
- Der Job erhält ein kurzlebiges GitHub-OIDC-Token und tauscht es gegen die Scopewall-Engine. Akzeptiert werden nur öffentliche Repositories, von GitHub gehostete Runner und dieser Workflow an einem Tag.
- Die Anwendung läuft in einem geschlossenen Netzwerk: Sie erreicht nichts außerhalb, und nur der Prüfer erreicht sie. Ihre Logs werden nicht hochgeladen.
- Die Job-Zusammenfassung und der Pull-Request-Kommentar zeigen nur Anzahlen, weil sie öffentlich sind. Die Befunde selbst werden als SARIF in Code Scanning hochgeladen. Die Liste der Warnungen des Repositorys erfordert Schreibzugriff; in einem Pull Request zeigt GitHub eine neue Warnung an einer geänderten Zeile jedem, der das Repository lesen kann, und in einem öffentlichen Repository ist das jeder.
- CloudBCP erhält nur die Claims des OIDC-Tokens, niemals Ihren Code oder Ihre Ergebnisse.
- Pull Requests aus Forks werden in zwei Stufen geprüft: Das Image wird ohne Token gebaut, und die Prüfung läuft danach von Ihrem Standard-Branch aus (`scopewall-report.yml`).

Funktionen, die Secrets benötigen, etwa Browser-Anmeldungen, sind in diesem kostenlosen Workflow nicht verfügbar. Für private Repositories, lokale Läufe und jede andere CI verwenden Sie eine kostenpflichtige Scopewall-Lizenz.

## Kontakt

CloudBCP Inc. — info@cloud-bcp.com
