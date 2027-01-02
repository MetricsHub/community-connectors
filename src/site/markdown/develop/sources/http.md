keywords: http source, rest api, redfish
description: Full reference for HTTP source including auth/session and resultContent strategy.

# http (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `http` when the target exposes REST/HTTP endpoints (for example Redfish or appliance APIs).

With `output: object`, the source gives the JSON or XML document of the response as an [object](../objects.html), which the mapping and the other sources read by name. Without it, the source gives the response as text.

## Syntax

```yaml
sources:
  systems:
    type: http
    method: get
    path: /redfish/v1/Systems
    output: object
```

The `=` values of the mapping read `systems["Members"][0]["@odata.id"]`. See [Objects: JSON and XML](../objects.html) for how to map its entries and request each of them.

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `http`. |
| `method` | No | `get` | HTTP method (`get`, `post`, `put`, `delete`). |
| `path` | Conditionally | None | Relative path on target endpoint. |
| `url` | Conditionally | None | Absolute URL. |
| `header` | No | None | Request headers (inline or `${file::...}`). |
| `body` | No | None | Request payload. |
| `authenticationToken` | No | None | Token value/expression used by HTTP extension, usually a reference to the source that extracts it. See [Authentication Token](#authentication-token). |
| `resultContent` | No | `body` | Response part: `body`, `header`, `all`, `http_status`. |
| `output` | No | `text` | `object` to parse the body, JSON or XML, into an [object](../objects.html#make-an-object). It needs `resultContent: body`. |
| `executeForEachEntryOf` | No | None | Execute request once per input row (`$1`, `$2`, ... placeholders). |
| `forEach` | No | None | Run once per entry of an object, or per row of a table, with `${= ... }` expressions in the fields (see [forEach](../objects.html#run-a-source-for-each-entry-foreach)). |
| `computes` | No | `[]` | Post-processing pipeline. |
| `forceSerialization` | No | `false` | Serialize execution via a per-connector, per-host lock (see the Sources overview). Default `false`. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |

> [!IMPORTANT]
> Define at least one of `path` or `url`. New connectors should generally prefer `path` with protocol configuration.

The fields `url`, `path`, `header`, `body` and `authenticationToken` interpolate their `${source::...}` references: each one must reference a text (see [Strict Content Types](../design-principles.html#strict-content-types)).

## Authentication Token

`authenticationToken` usually references the source that extracts the token from a login response. That source must end in text: the token is its whole first line as the script printed it, without its LF or CR LF ending (a lone CR does not end the line); a `;` in the line is part of the token. This holds from MetricsHub Community 3.9.09; earlier versions took the text up to its first `;`. A table there is rejected (`TABLE_INTERPOLATED`).

Extract the token as a text, with an `awk` that prints only the token:

```yaml
beforeAll:
  login:
    type: http
    method: post
    path: /api/login
    body: '{ "user": "%{esc(json)::USERNAME}", "password": "%{esc(json)::PASSWORD}" }'
    output: object
    computes:
    # {"token":"abc123"} gives abc123
    - type: awk
      script: BEGIN { print input["token"] }
monitors:
  enclosure:
    simple:
      sources:
        inventory:
          type: http
          path: /api/enclosure
          authenticationToken: ${source::beforeAll.login}
```

## Recommended Pattern

- Use `beforeAll` for login/session bootstrap, then reuse tokens/headers.
- Write `output: object` when the response is JSON or XML.
- Use [`forEach`](../objects.html#run-a-source-for-each-entry-foreach) to request each entry of a list: `path: ${= server["@odata.id"]}`.
- Reference one source from every monitor that reads the same endpoint, instead of requesting it again.
- Keep response scope narrow (`?$select=...` when API supports it).

## Common Mistakes

- Pulling huge payloads and filtering later.
- Mixing relative `path` and absolute `url` inconsistently in one connector.
- Forgetting `resultContent` and trying to parse headers as body.
- Applying a table compute, or the `mapping`, to the HTTP result directly: it is text, and the connector does not load (`TEXT_FEEDS_TABLE`). Write `output: object`, or convert the text with `toTable` or `awk` (with `output: table`).
- Referencing a table in `url`, `path`, `header`, `body` or `authenticationToken`: the connector does not load (`TABLE_INTERPOLATED`). Reference a source that ends in text, such as an `awk` that prints the value.
- Using body parsing for simple health checks.

## Community Examples

- [Redfish](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/Redfish/Redfish.yaml)

> [!NOTE]
> `resultContent: http_status` is the preferred pattern for cheap status-only calls. Keep `resultContent: body` for payload extraction.
