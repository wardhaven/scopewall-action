[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | **Français** | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> Ce document est une traduction du README anglais. En cas de divergence, la version anglaise fait foi.

# Vérification Scopewall pour les dépôts publics

Ce dépôt contient les workflows GitHub Actions réutilisables qui vérifient gratuitement l'application d'un dépôt public avec [Scopewall](https://github.com/wardhaven). Scopewall conserve chaque test de sécurité dans votre dépôt sous forme de code : `scopewall.yaml` déclare comment chaque endpoint doit se comporter, et le workflow le vérifie à chaque pull request avec de vraies requêtes HTTP envoyées à votre application en cours d'exécution.

Ce dépôt ne contient que des fichiers de workflow et ce README. Scopewall est un logiciel propriétaire de CloudBCP Inc. et fait partie de la suite de sécurité Wardhaven.

## Utilisation

1. Écrivez `scopewall.yaml` avec `sw init` et vérifiez-le avec `sw lint` (tous deux dans la CLI gratuite).
2. Exécutez `sw init --ci`. Il écrit deux courts fichiers de workflow : `.github/workflows/scopewall.yml` et `.github/workflows/scopewall-report.yml`.
3. Poussez vers votre dépôt public. Chaque pull request et chaque push sur `main` est vérifié.

Le premier fichier appelle la vérification ainsi :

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

Appelez toujours un tag (`@v0` ou `@v0.1.0-alpha.1`) ; une branche ou le SHA d'un commit est refusé.

## Entrées

| Entrée | Défaut | Signification |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | Chemin du fichier de spécification. |
| `dockerfile` | `Dockerfile` | Chemin du Dockerfile qui construit votre application. |
| `context` | `.` | Contexte de build Docker. |
| `port` | `8080` | Port sur lequel votre application écoute dans son conteneur. |
| `health_path` | `/` | Chemin qui répond une fois l'application prête. |
| `safety` | `safe` | Niveau de sécurité le plus élevé à exécuter : `safe`, `intrusive` ou `destructive`. |

Tous les chemins sont relatifs à la racine du dépôt. Aucune autre entrée, étape, variable d'environnement ni aucun secret ne peut être transmis.

## Fonctionnement

- L'application est construite uniquement à partir de votre Dockerfile, sans arguments de build ni secrets.
- Le job obtient un jeton OIDC GitHub de courte durée et l'échange contre le moteur Scopewall. Seuls sont acceptés les dépôts publics, les runners hébergés par GitHub et ce workflow appelé par un tag.
- L'application s'exécute sur un réseau fermé : elle ne peut rien atteindre à l'extérieur, et seul le vérificateur peut l'atteindre. Ses journaux ne sont pas téléversés.
- Le résumé du job et le commentaire de la pull request n'affichent que des nombres, car ils sont publics. Les constats eux-mêmes sont téléversés en SARIF dans code scanning. La liste des alertes du dépôt nécessite un accès en écriture ; sur une pull request, GitHub affiche une nouvelle alerte sur une ligne modifiée à toute personne qui peut lire le dépôt, c'est-à-dire tout le monde dans un dépôt public.
- CloudBCP ne reçoit que les claims du jeton OIDC, jamais votre code ni vos résultats.
- Les pull requests provenant de forks sont vérifiées en deux étapes : l'image est construite sans aucun jeton, puis la vérification s'exécute depuis votre branche par défaut (`scopewall-report.yml`).

Les fonctions qui nécessitent des secrets, comme les connexions par navigateur, ne sont pas disponibles dans ce workflow gratuit. Pour les dépôts privés, les exécutions locales et toute autre CI, utilisez une licence Scopewall payante.

## Contact

CloudBCP Inc. — info@cloud-bcp.com
