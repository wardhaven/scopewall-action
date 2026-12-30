[English](../README.md) | [日本語](README.ja.md) | **Español** | [Português (Brasil)](README.pt-BR.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [한국어](README.ko.md) | [繁體中文](README.zh-Hant.md) | [简体中文](README.zh-Hans.md) | [Italiano](README.it.md)

> Este documento es una traducción del README en inglés. Si difieren, prevalece la versión en inglés.

# Comprobación de Scopewall para repositorios públicos

Este repositorio contiene los flujos de trabajo reutilizables de GitHub Actions que comprueban la aplicación de un repositorio público con [Scopewall](https://github.com/wardhaven), de forma gratuita. Scopewall mantiene cada prueba de seguridad en tu repositorio como código: `scopewall.yaml` declara cómo debe comportarse cada endpoint, y el flujo de trabajo lo verifica con peticiones HTTP reales contra tu aplicación en ejecución en cada pull request.

Este repositorio contiene solo archivos de flujo de trabajo y este README. Scopewall es software propietario de CloudBCP Inc. y forma parte de la suite de seguridad Wardhaven.

## Uso

1. Escribe `scopewall.yaml` con `sw init` y compruébalo con `sw lint` (ambos en la CLI gratuita).
2. Ejecuta `sw init --ci`. Escribe dos archivos de flujo de trabajo cortos: `.github/workflows/scopewall.yml` y `.github/workflows/scopewall-report.yml`.
3. Haz push a tu repositorio público. Se comprueban cada pull request y cada push a `main`.

El primer archivo llama a la comprobación así:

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

Llama siempre a una etiqueta (`@v0` o `@v0.1.0-alpha.1`); una rama o el SHA de un commit se rechazan.

## Entradas

| Entrada | Valor por defecto | Significado |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | Ruta del archivo de especificación. |
| `dockerfile` | `Dockerfile` | Ruta del Dockerfile que construye tu aplicación. |
| `context` | `.` | Contexto de construcción de Docker. |
| `port` | `8080` | Puerto en el que escucha tu aplicación dentro de su contenedor. |
| `health_path` | `/` | Ruta que responde cuando la aplicación está lista. |
| `safety` | `safe` | Nivel de seguridad más alto que se ejecuta: `safe`, `intrusive` o `destructive`. |

Todas las rutas son relativas a la raíz del repositorio. No se puede pasar ninguna otra entrada, paso, variable de entorno ni secreto.

## Cómo funciona

- La aplicación se construye solo a partir de tu Dockerfile, sin argumentos de construcción ni secretos.
- El trabajo obtiene un token OIDC de GitHub de corta duración y lo intercambia por el motor de Scopewall. Solo se aceptan repositorios públicos, runners alojados por GitHub y este flujo de trabajo en una etiqueta.
- La aplicación se ejecuta en una red cerrada: no puede llegar a nada exterior y solo el verificador puede llegar a ella. Sus registros no se suben.
- El resumen del trabajo y el comentario del pull request muestran solo recuentos, porque son públicos. Los hallazgos se suben como SARIF a code scanning. La lista de alertas del repositorio requiere acceso de escritura; en un pull request, GitHub muestra una alerta nueva en una línea modificada a cualquiera que pueda leer el repositorio, y en un repositorio público eso es cualquiera.
- CloudBCP recibe solo las afirmaciones (claims) del token OIDC, nunca tu código ni tus resultados.
- Los pull requests desde forks se comprueban en dos etapas: la imagen se construye sin ningún token y la comprobación se ejecuta después desde tu rama por defecto (`scopewall-report.yml`).

Las funciones que necesitan secretos, como los inicios de sesión en el navegador, no están disponibles en este flujo de trabajo gratuito. Para repositorios privados, ejecuciones locales y cualquier otra CI, usa una licencia de pago de Scopewall.

## Contacto

CloudBCP Inc. — info@cloud-bcp.com
