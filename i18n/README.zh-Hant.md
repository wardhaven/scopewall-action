[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [한국어](README.ko.md) | **繁體中文** | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> 本文件譯自英文 README。若內容有出入，以英文版為準。

# 公開儲存庫的 Scopewall 檢查

本儲存庫存放可重複使用的 GitHub Actions 工作流程，用 [Scopewall](https://github.com/wardhaven) 免費檢查公開儲存庫的應用程式。Scopewall 將每一項安全測試以程式碼的形式保留在您的儲存庫中：`scopewall.yaml` 宣告每個端點應有的行為，工作流程會在每個拉取請求時，對執行中的應用程式送出真實的 HTTP 請求加以驗證。

本儲存庫只包含工作流程檔案與這份 README。Scopewall 本身是 CloudBCP Inc. 的專有軟體，屬於安全產品套件 Wardhaven。

## 使用方式

1. 用 `sw init` 撰寫 `scopewall.yaml`，再用 `sw lint` 檢查（兩者都在免費版 CLI 中）。
2. 執行 `sw init --ci`。它會寫入兩個簡短的工作流程檔案：`.github/workflows/scopewall.yml` 與 `.github/workflows/scopewall-report.yml`。
3. 推送到您的公開儲存庫。每個拉取請求以及每次推送到 `main` 都會受到檢查。

第一個檔案以如下方式呼叫檢查：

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

請一律以標籤（`@v0` 或 `@v0.1.0-alpha.1`）呼叫；分支或提交的 SHA 會被拒絕。

## 輸入

| 輸入 | 預設值 | 意義 |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | 規格檔案的路徑。 |
| `dockerfile` | `Dockerfile` | 建置應用程式的 Dockerfile 路徑。 |
| `context` | `.` | Docker 建置上下文。 |
| `port` | `8080` | 應用程式在容器內監聽的連接埠。 |
| `health_path` | `/` | 應用程式就緒後會回應的路徑。 |
| `safety` | `safe` | 要執行的最高安全等級：`safe`、`intrusive` 或 `destructive`。 |

所有路徑都相對於儲存庫根目錄。無法傳入其他任何輸入、步驟、環境變數或機密。

## 運作方式

- 應用程式只從您的 Dockerfile 建置，不帶建置參數，也不帶機密。
- 作業取得短效的 GitHub OIDC 權杖，並用它換取 Scopewall 引擎。只接受公開儲存庫、GitHub 託管的執行器，以及以標籤呼叫的本工作流程。
- 應用程式在封閉的網路中執行：它無法連到任何外部位置，只有檢查器能連到它。它的日誌不會上傳。
- 作業摘要與拉取請求留言是公開的，因此只顯示數量。發現的問題本身以 SARIF 上傳到 code scanning。查看儲存庫的警示清單需要寫入權限；在拉取請求中，GitHub 會把已變更行上的新警示顯示給任何能讀取該儲存庫的人，而在公開儲存庫中這就是所有人。
- CloudBCP 只收到 OIDC 權杖的聲明（claims），絕不會收到您的程式碼或結果。
- 來自分支（fork）的拉取請求分兩階段檢查：先在沒有任何權杖的情況下建置映像，之後再從您的預設分支執行檢查（`scopewall-report.yml`）。

需要機密的功能（例如瀏覽器登入）在這個免費工作流程中無法使用。私有儲存庫、本機執行與其他任何 CI，請使用 Scopewall 的付費授權。

## 聯絡方式

CloudBCP Inc. — info@cloud-bcp.com
