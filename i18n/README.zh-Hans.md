[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | **简体中文** | [Italiano](README.it.md)

> 本文档译自英文 README。如内容有出入，以英文版为准。

# 面向公开仓库的 Scopewall 检查

本仓库存放可复用的 GitHub Actions 工作流，用 [Scopewall](https://github.com/wardhaven) 免费检查公开仓库的应用程序。Scopewall 将每一项安全测试以代码的形式保留在你的仓库中：`scopewall.yaml` 声明每个端点应有的行为，工作流会在每个拉取请求时，向运行中的应用发送真实的 HTTP 请求进行验证。

本仓库只包含工作流文件和这份 README。Scopewall 本身是 CloudBCP Inc. 的专有软件，属于安全产品套件 Wardhaven。

## 用法

1. 用 `sw init` 编写 `scopewall.yaml`，再用 `sw lint` 检查（两者都在免费版 CLI 中）。
2. 运行 `sw init --ci`。它会写入两个简短的工作流文件：`.github/workflows/scopewall.yml` 和 `.github/workflows/scopewall-report.yml`。
3. 推送到你的公开仓库。每个拉取请求以及每次推送到 `main` 都会被检查。

第一个文件这样调用检查：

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

请始终以标签（`@v0` 或 `@v0.1.0-alpha.1`）调用；分支或提交的 SHA 会被拒绝。

## 输入

| 输入 | 默认值 | 含义 |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | 规格文件的路径。 |
| `dockerfile` | `Dockerfile` | 构建应用的 Dockerfile 路径。 |
| `context` | `.` | Docker 构建上下文。 |
| `port` | `8080` | 应用在容器内监听的端口。 |
| `health_path` | `/` | 应用就绪后会响应的路径。 |
| `safety` | `safe` | 要运行的最高安全级别：`safe`、`intrusive` 或 `destructive`。 |

所有路径都相对于仓库根目录。不能传入其他任何输入、步骤、环境变量或密钥。

## 工作原理

- 应用只从你的 Dockerfile 构建，不带构建参数，也不带密钥。
- 作业获取短时有效的 GitHub OIDC 令牌，并用它换取 Scopewall 引擎。只接受公开仓库、GitHub 托管的运行器，以及以标签调用的本工作流。
- 应用在封闭的网络中运行：它无法访问任何外部地址，只有检查器能访问它。它的日志不会上传。
- 作业摘要和拉取请求评论是公开的，因此只显示数量。发现的问题本身以 SARIF 上传到 code scanning。查看仓库的警报列表需要写权限；在拉取请求中，GitHub 会把已修改行上的新警报显示给任何能读取该仓库的人，而在公开仓库中这就是所有人。
- CloudBCP 只收到 OIDC 令牌的声明（claims），绝不会收到你的代码或结果。
- 来自 fork 的拉取请求分两个阶段检查：先在没有任何令牌的情况下构建镜像，之后再从你的默认分支运行检查（`scopewall-report.yml`）。

需要密钥的功能（例如浏览器登录）在这个免费工作流中不可用。私有仓库、本地运行和其他任何 CI，请使用 Scopewall 的付费许可证。

## 联系方式

CloudBCP Inc. — info@cloud-bcp.com
