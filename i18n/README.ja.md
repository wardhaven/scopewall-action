[English](../README.md) | **日本語** | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> この文書は英語の README からの翻訳です。内容が食い違う場合は英語版が優先します。

# 公開リポジトリ向けの Scopewall の検査

このリポジトリには、公開リポジトリのアプリケーションを [Scopewall](https://github.com/wardhaven) で無料で検査する、GitHub Actions の再利用ワークフローがあります。Scopewall は、すべてのセキュリティテストをコードとしてリポジトリに残します。`scopewall.yaml` に各エンドポイントがどう振る舞うべきかを宣言すると、ワークフローがプルリクエストのたびに、動いているアプリに実際の HTTP リクエストを送って確かめます。

このリポジトリにあるのは、ワークフローのファイルとこの README だけです。Scopewall 自体は CloudBCP株式会社のプロプライエタリなソフトウェアで、セキュリティ製品群 Wardhaven のひとつです。

## 使い方

1. `sw init` で `scopewall.yaml` を書き、`sw lint` で確かめます（どちらも無料版の CLI にあります）。
2. `sw init --ci` を実行します。短いワークフローのファイルを2つ書きます：`.github/workflows/scopewall.yml` と `.github/workflows/scopewall-report.yml`。
3. 公開リポジトリに push します。すべてのプルリクエストと `main` へのすべての push が検査されます。

1つ目のファイルは、次のように検査を呼び出します：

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

必ずタグ（`@v0` または `@v0.1.0-alpha.1`）で呼び出してください。ブランチやコミットの SHA では拒否されます。

## 入力

| 入力 | 既定値 | 意味 |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | 仕様ファイルのパス。 |
| `dockerfile` | `Dockerfile` | アプリをビルドする Dockerfile のパス。 |
| `context` | `.` | Docker のビルドコンテキスト。 |
| `port` | `8080` | アプリがコンテナの中で待ち受けるポート。 |
| `health_path` | `/` | アプリの準備ができたら応答するパス。 |
| `safety` | `safe` | 実行する最も高い安全レベル：`safe`、`intrusive`、`destructive`。 |

パスはすべてリポジトリのルートからの相対パスです。これ以外の入力、手順、環境変数、秘密情報は渡せません。

## 仕組み

- アプリは、ビルド引数も秘密情報もなしに、あなたの Dockerfile だけからビルドされます。
- ジョブは短命な GitHub の OIDC トークンを受け取り、それを Scopewall のエンジンと交換します。受け付けるのは、公開リポジトリ、GitHub がホストするランナー、タグで呼ばれたこのワークフローだけです。
- アプリは閉じたネットワークで動きます：外には一切出られず、アプリに届くのは検査のコンテナだけです。アプリのログはアップロードしません。
- ジョブの要約とプルリクエストのコメントは公開されるため、件数だけを表示します。検出の内容は SARIF としてコードスキャンにアップロードされます。リポジトリのアラートの一覧を見るには、書き込み権限が必要です。プルリクエストでは、GitHub は新しいアラートを、変更された行に、リポジトリを読めるすべての人へ表示します。公開リポジトリでは、それは誰でもです。
- CloudBCP が受け取るのは OIDC トークンのクレームだけで、あなたのコードや結果は受け取りません。
- フォークからのプルリクエストは2段で検査します：トークンなしでイメージをビルドし、その後、既定ブランチから検査を実行します（`scopewall-report.yml`）。

ブラウザでのログインなど、秘密情報を必要とする機能は、この無料のワークフローでは使えません。非公開のリポジトリ、手元での実行、その他の CI には、Scopewall の有料ライセンスをお使いください。

## 連絡先

CloudBCP株式会社 — info@cloud-bcp.com
