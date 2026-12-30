[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | **Italiano**

> Questo documento è una traduzione del README in inglese. In caso di differenze, prevale la versione inglese.

# Controllo Scopewall per repository pubblici

Questo repository contiene i workflow riutilizzabili di GitHub Actions che controllano gratuitamente l'applicazione di un repository pubblico con [Scopewall](https://github.com/wardhaven). Scopewall mantiene ogni test di sicurezza nel tuo repository come codice: `scopewall.yaml` dichiara come deve comportarsi ogni endpoint, e il workflow lo verifica a ogni pull request con richieste HTTP reali verso la tua applicazione in esecuzione.

Questo repository contiene solo file di workflow e questo README. Scopewall è software proprietario di CloudBCP Inc. e fa parte della suite di sicurezza Wardhaven.

## Utilizzo

1. Scrivi `scopewall.yaml` con `sw init` e controllalo con `sw lint` (entrambi nella CLI gratuita).
2. Esegui `sw init --ci`. Scrive due brevi file di workflow: `.github/workflows/scopewall.yml` e `.github/workflows/scopewall-report.yml`.
3. Esegui il push nel tuo repository pubblico. Ogni pull request e ogni push su `main` vengono controllati.

Il primo file richiama il controllo così:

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

Richiama sempre un tag (`@v0` o `@v0.1.0-alpha.1`); un branch o lo SHA di un commit vengono rifiutati.

## Input

| Input | Predefinito | Significato |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | Percorso del file di specifica. |
| `dockerfile` | `Dockerfile` | Percorso del Dockerfile che costruisce la tua applicazione. |
| `context` | `.` | Contesto di build di Docker. |
| `port` | `8080` | Porta su cui l'applicazione è in ascolto nel suo container. |
| `health_path` | `/` | Percorso che risponde quando l'applicazione è pronta. |
| `safety` | `safe` | Livello di sicurezza più alto da eseguire: `safe`, `intrusive` o `destructive`. |

Tutti i percorsi sono relativi alla radice del repository. Non è possibile passare altri input, passi, variabili d'ambiente o segreti.

## Come funziona

- L'applicazione viene costruita solo dal tuo Dockerfile, senza argomenti di build e senza segreti.
- Il job ottiene un token OIDC di GitHub di breve durata e lo scambia con il motore di Scopewall. Sono accettati solo repository pubblici, runner ospitati da GitHub e questo workflow richiamato tramite tag.
- L'applicazione gira su una rete chiusa: non può raggiungere nulla all'esterno, e solo il verificatore può raggiungerla. I suoi log non vengono caricati.
- Il riepilogo del job e il commento della pull request mostrano solo dei conteggi, perché sono pubblici. I risultati veri e propri vengono caricati come SARIF in code scanning. L'elenco degli avvisi del repository richiede l'accesso in scrittura; in una pull request, GitHub mostra un nuovo avviso su una riga modificata a chiunque possa leggere il repository, e in un repository pubblico questo significa chiunque.
- CloudBCP riceve solo i claim del token OIDC, mai il tuo codice né i tuoi risultati.
- Le pull request provenienti da fork vengono controllate in due fasi: l'immagine viene costruita senza alcun token, e il controllo viene eseguito poi dal tuo branch predefinito (`scopewall-report.yml`).

Le funzioni che richiedono segreti, come gli accessi tramite browser, non sono disponibili in questo workflow gratuito. Per repository privati, esecuzioni locali e qualsiasi altra CI, usa una licenza Scopewall a pagamento.

## Contatti

CloudBCP Inc. — info@cloud-bcp.com
