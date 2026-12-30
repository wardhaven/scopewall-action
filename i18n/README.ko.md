[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | **한국어** | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> 이 문서는 영어 README를 번역한 것입니다. 내용이 다를 경우 영어판이 우선합니다.

# 공개 저장소를 위한 Scopewall 검사

이 저장소에는 공개 저장소의 애플리케이션을 [Scopewall](https://github.com/wardhaven)로 무료로 검사하는 GitHub Actions 재사용 워크플로가 있습니다. Scopewall은 모든 보안 테스트를 코드로 저장소에 남깁니다. `scopewall.yaml`에 각 엔드포인트가 어떻게 동작해야 하는지 선언하면, 워크플로가 풀 리퀘스트마다 실행 중인 앱에 실제 HTTP 요청을 보내 확인합니다.

이 저장소에는 워크플로 파일과 이 README만 있습니다. Scopewall 자체는 CloudBCP Inc.의 독점 소프트웨어이며 보안 제품군 Wardhaven의 일부입니다.

## 사용법

1. `sw init`으로 `scopewall.yaml`을 작성하고 `sw lint`로 확인합니다(둘 다 무료 CLI에 있습니다).
2. `sw init --ci`를 실행합니다. 짧은 워크플로 파일 두 개를 씁니다: `.github/workflows/scopewall.yml`과 `.github/workflows/scopewall-report.yml`.
3. 공개 저장소에 push합니다. 모든 풀 리퀘스트와 `main`으로의 모든 push가 검사됩니다.

첫 번째 파일은 다음과 같이 검사를 호출합니다:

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

항상 태그(`@v0` 또는 `@v0.1.0-alpha.1`)로 호출하십시오. 브랜치나 커밋 SHA는 거부됩니다.

## 입력

| 입력 | 기본값 | 의미 |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | 사양 파일의 경로. |
| `dockerfile` | `Dockerfile` | 앱을 빌드하는 Dockerfile의 경로. |
| `context` | `.` | Docker 빌드 컨텍스트. |
| `port` | `8080` | 앱이 컨테이너 안에서 수신하는 포트. |
| `health_path` | `/` | 앱이 준비되면 응답하는 경로. |
| `safety` | `safe` | 실행할 가장 높은 안전 수준: `safe`, `intrusive` 또는 `destructive`. |

모든 경로는 저장소 루트를 기준으로 한 상대 경로입니다. 그 밖의 입력, 단계, 환경 변수, 시크릿은 전달할 수 없습니다.

## 동작 방식

- 앱은 빌드 인수와 시크릿 없이 오직 여러분의 Dockerfile로만 빌드됩니다.
- 작업은 수명이 짧은 GitHub OIDC 토큰을 받아 Scopewall 엔진과 교환합니다. 공개 저장소, GitHub 호스팅 러너, 태그로 호출된 이 워크플로만 허용됩니다.
- 앱은 닫힌 네트워크에서 실행됩니다. 외부에는 전혀 접근할 수 없고, 검사기만 앱에 접근할 수 있습니다. 앱의 로그는 업로드하지 않습니다.
- 작업 요약과 풀 리퀘스트 댓글은 공개되므로 개수만 표시합니다. 발견 사항은 SARIF로 code scanning에 업로드됩니다. 저장소의 경고 목록을 보려면 쓰기 권한이 필요합니다. 풀 리퀘스트에서는 GitHub가 변경된 줄의 새 경고를 저장소를 읽을 수 있는 모든 사람에게 보여 주며, 공개 저장소에서는 그것이 누구나입니다.
- CloudBCP는 OIDC 토큰의 클레임만 받으며, 여러분의 코드나 결과는 절대 받지 않습니다.
- 포크에서 온 풀 리퀘스트는 두 단계로 검사합니다. 토큰 없이 이미지를 빌드한 뒤, 기본 브랜치에서 검사를 실행합니다(`scopewall-report.yml`).

브라우저 로그인처럼 시크릿이 필요한 기능은 이 무료 워크플로에서 사용할 수 없습니다. 비공개 저장소, 로컬 실행, 그 밖의 CI에는 Scopewall 유료 라이선스를 사용하십시오.

## 연락처

CloudBCP Inc. — info@cloud-bcp.com
