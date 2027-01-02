keywords: detection, http, rest, resultContent, authenticationCheck
description: Reference for the HTTP detection criterion, including status/body matching patterns.

# Detection by HTTP

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When to Use

Use `http` when connector eligibility can be validated through a REST or web endpoint.
Typical checks: product signature in body, auth header behavior, or explicit HTTP status validation.

## Syntax

```yaml
connector:
  detection:
    criteria:
    - type: http
      method: GET
      path: /redfish/v1/Systems
      header: "Authorization: Basic ${BASIC_AUTH_BASE64}"
      resultContent: body
      expectedResult: redfish
      errorMessage: Invalid credentials / not a redfish system
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | - | `http`. |
| `method` | No | `GET` | HTTP method (`GET`, `POST`, `PUT`, `DELETE`). |
| `path` | Cond. | none | Path (related to specified protocol/host/port from HTTP config in MetricsHub). |
| `url` | Cond. | none | Absolute/base URL override. |
| `header` | No | none | Request headers string or embedded-file reference. |
| `body` | No | none | Request body string or embedded-file reference. |
| `resultContent` | No | `body` | Which response part to match: `body`, `header`, `all`, `http_status`. |
| `authenticationToken` | No | none | Optional token injected in request content. |
| `authenticationCheck` | No | `false` | Marks the criterion whose success proves the configured credentials: its outcome is the connector's `metricshub.host.up{protocol="http", check="authentication"}` series. See [Authentication Check](#authentication-check). |
| `expectedResult` | No | none | [Regular expression](../references-and-expressions.html#regular-expressions) matched against selected `resultContent`. |
| `errorMessage` | No | none | Connector-authored failure context (for logs/reporting). |
| `forceSerialization` | No | `false` | Guarantees operations are performed sequentially against one host. |

At least one of `path` or `url` must be provided.

## Runtime Behavior

- The specified HTTP request is performed against the targeted host.
- For HTTP status `>= 400`, request processing returns an empty result string.
- If `expectedResult` is absent: criterion succeeds only if selected result is non-empty.
- If `expectedResult` is present: case-insensitive regex match on selected result.

See below example on how the selected HTTP response content is matched with `expectedResult`:

> [!TABS]
>
> - <span class="fa-regular fa-circle-check"></span> Criterion
>
>   ```yaml
>   - type: http
>     method: GET
>     path: /redfish/v1
>     resultContent: body
>     expectedResult: RedfishVersion
>   ```
>
> - <span class="fa-solid fa-globe"></span> Result
>
>   Selected result (`resultContent: body`):
>
>   ```json
>   {
>     "@odata.type": "#ServiceRoot.v1_15_0.ServiceRoot",
>     "RedfishVersion": "1.17.0"
>   }
>   ```
>
>   ✅ The criterion passes because the selected response content matches `expectedResult: RedfishVersion`.

> [!WARNING]
> `expectedResult` only needs to match one line of the selected result content. In HTTP responses, line breaks in JSON, HTML, or similar text are often incidental and may change over time. Avoid regular expressions that rely on exact line boundaries or formatting unless that structure is known to be stable.

## Authentication Check

MetricsHub reports whether the host accepts the configured credentials in `metricshub.host.up{protocol="http", check="authentication", connector_id="<connector>"}`. Only the connector knows which request proves the credentials, so it flags that criterion with `authenticationCheck: true`, after an anonymous identity criterion, as [Redfish](#examples) does.

The flag does not change whether the criterion passes. Each time the flagged criterion runs, it gives the value of the series:

| Outcome of the flagged criterion | `check="authentication"` |
| --- | --- |
| It passes, and the answer is neither `401` nor `403` | `1` |
| `401` or `403`, even when the result matches `expectedResult` | `0` |
| Any other answer that fails the criterion: `404`, `500`, a body that does not match `expectedResult` | `0` |
| No answer: timeout, refused connection | no value |

- **Choose the request.** Flag the request that sends the credentials and that a valid account can always read, whatever its role: a collection or a version endpoint, not a resource that only an administrator can see. Prefer a request that leaves nothing on the device. A connector that sends no credentials has nothing to flag.
- **Login that opens a session.** A criterion cannot close a session. When the only credential check is a login that opens one (a session token, a key to delete afterwards), flag it in `detection.criteria` only, and give the connector `healthChecks` that send no credentials. The login is then sent once per detection, not at each collect. Without such health checks, do not flag it: each collect would leave one more session open.
- **One flag.** Flag at most one criterion in `detection.criteria`, and at most one in `healthChecks`, counting the criteria inherited through `extends`: a connector keeps one authentication verdict, from its first criterion that gives one. The engine reads the flag only on an `http` criterion and on a `commandLine` criterion run on the collector (see [Verifying the Credentials of a Local Command](command-line.html#verifying-the-credentials-of-a-local-command)), and silently ignores it anywhere else. `ConnectorLibraryIT` checks both rules.
- **Identity first.** In automatic detection, the criteria after the first failed criterion of a connector are not sent, whatever their protocol, and the engine never reorders the criteria. Put an anonymous identity criterion before the flagged one, as Redfish does: the credentials then reach only the devices that the connector matches. Forced connectors (`+<ConnectorId>`) and re-validation still run every criterion.
- **Health checks.** At each collect, the re-validation of a connector runs its `healthChecks` instead of its detection criteria (see [Connector Structure](../connector-structure.html#healthchecks-object)). The series is refreshed at each detection, and at each collect only when a health check is flagged. With the flag on a detection criterion only, the value of the last detection is exported at each collect: after a password change on the device, it can stay at `1` until the next detection.
- **Lifetime.** A connector that automatic detection detected keeps its series, a `0` included, when a later detection drops it, for example after a password change. A candidate that no detection ever detected has no series. When a flagged criterion of such a candidate gets a `401` or a `403` and no connector of the host uses HTTP, MetricsHub reports `metricshub.host.up{protocol="http", check="authentication"}` = `0`, without `connector_id`. An interrupted run (job timeout, reload) keeps the previous value.
- **Hidden answer.** The answer of a login is a session token: when the flagged criterion passes, the `StatusInformation` of the connector does not show its answer. A failed one still shows it. The request is shown with its macros, such as `${PASSWORD}`, never with their values.
- **Emulation.** A replay gives `1` for a passing criterion, `0` for a failing one or a recording of a `401` or `403`, and no value when no recording matches the request.
- **Compatibility.** MetricsHub versions without this feature ignore the field.

## Recommended Pattern

- Prefer two-stage detection for authenticated APIs:
    1. endpoint availability check (`http_status` = `200` or expected redirect/auth code)
    2. authenticated functional check, flagged `authenticationCheck: true`
- For robust product checks, validate status and body separately.
- Keep detection payloads minimal.

## Common Mistakes

- Matching body while endpoint actually returns relevant signal in headers or status.
- Using wide body regexes that accidentally match generic HTML or proxy responses.
- Performing large JSON requests in detection when a tiny health endpoint exists.

## Examples

Community example — the two `http` criteria of [Redfish](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/Redfish/Redfish.yaml), included directly from the connector source: the service root first, without credentials, then the authenticated request, flagged `authenticationCheck: true` (`resultContent` is not set, so it defaults to `body`):

<!-- MACRO{snippet|id=httpCriterion|file=src/main/connector/hardware/Redfish/Redfish.yaml} -->
