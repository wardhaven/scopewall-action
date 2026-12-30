[English](../README.md) | [日本語](README.ja.md) | [Español](README.es.md) | **Português (Brasil)** | [Deutsch](README.de.md) | [Français](README.fr.md) | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> Este documento é uma tradução do README em inglês. Em caso de divergência, prevalece a versão em inglês.

# Verificação do Scopewall para repositórios públicos

Este repositório contém os workflows reutilizáveis do GitHub Actions que verificam a aplicação de um repositório público com o [Scopewall](https://github.com/wardhaven), gratuitamente. O Scopewall mantém cada teste de segurança no seu repositório como código: `scopewall.yaml` declara como cada endpoint deve se comportar, e o workflow verifica isso com requisições HTTP reais contra a sua aplicação em execução a cada pull request.

Este repositório contém apenas arquivos de workflow e este README. O Scopewall é software proprietário da CloudBCP Inc. e faz parte da suíte de segurança Wardhaven.

## Uso

1. Escreva `scopewall.yaml` com `sw init` e verifique-o com `sw lint` (ambos na CLI gratuita).
2. Execute `sw init --ci`. Ele grava dois arquivos de workflow curtos: `.github/workflows/scopewall.yml` e `.github/workflows/scopewall-report.yml`.
3. Faça push para o seu repositório público. Cada pull request e cada push para `main` são verificados.

O primeiro arquivo chama a verificação assim:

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

Sempre chame uma tag (`@v0` ou `@v0.1.0-alpha.1`); um branch ou o SHA de um commit é recusado.

## Entradas

| Entrada | Padrão | Significado |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | Caminho do arquivo de especificação. |
| `dockerfile` | `Dockerfile` | Caminho do Dockerfile que constrói a sua aplicação. |
| `context` | `.` | Contexto de build do Docker. |
| `port` | `8080` | Porta em que a sua aplicação escuta no contêiner. |
| `health_path` | `/` | Caminho que responde quando a aplicação está pronta. |
| `safety` | `safe` | Nível de segurança mais alto a executar: `safe`, `intrusive` ou `destructive`. |

Todos os caminhos são relativos à raiz do repositório. Nenhuma outra entrada, etapa, variável de ambiente ou segredo pode ser passado.

## Como funciona

- A aplicação é construída apenas a partir do seu Dockerfile, sem argumentos de build e sem segredos.
- O job obtém um token OIDC do GitHub de curta duração e o troca pelo motor do Scopewall. Só são aceitos repositórios públicos, runners hospedados pelo GitHub e este workflow em uma tag.
- A aplicação roda em uma rede fechada: não alcança nada externo, e só o verificador a alcança. Os logs dela não são enviados.
- O resumo do job e o comentário no pull request mostram apenas contagens, porque são públicos. Os achados são enviados como SARIF para o code scanning. A lista de alertas do repositório exige acesso de escrita; em um pull request, o GitHub mostra um alerta novo em uma linha alterada a qualquer pessoa que possa ler o repositório, o que em um repositório público é qualquer pessoa.
- A CloudBCP recebe apenas as claims do token OIDC, nunca o seu código nem os seus resultados.
- Pull requests de forks são verificados em duas etapas: a imagem é construída sem nenhum token, e a verificação roda depois a partir do seu branch padrão (`scopewall-report.yml`).

Recursos que precisam de segredos, como logins no navegador, não estão disponíveis neste workflow gratuito. Para repositórios privados, execuções locais e qualquer outra CI, use uma licença paga do Scopewall.

## Contato

CloudBCP Inc. — info@cloud-bcp.com
