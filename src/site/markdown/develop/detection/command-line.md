keywords: detection, commandLine, os command, authenticationCheck
description: Reference for the commandLine detection criterion in MetricsHub connectors.

# Detection by Command Line

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When to Use

Use `commandLine` when the most reliable fingerprint is available through a shell command output.
Typical cases are Unix/Linux tools (`uname`, `ipmitool`, vendor CLIs) and host-side utility checks.

## Syntax

```yaml
connector:
  detection:
    criteria:
    - type: commandLine
      commandLine: /usr/bin/uname
      expectedResult: Linux
      errorMessage: Not a Linux host
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | - | `commandLine` |
| `commandLine` | Yes | - | Command string to execute. Must be non-blank. |
| `expectedResult` | No | none | [Regular expression](../references-and-expressions.html#regular-expressions) used to validate command output. |
| `executeLocally` | No | `false` | Run on the machine running MetricsHub instead of the monitored host. The user must configure `localCommand`. |
| `authenticationCheck` | No | `false` | With `executeLocally: true`, marks the command whose success proves the configured credentials. See [Verifying the Credentials of a Local Command](#verifying-the-credentials-of-a-local-command). |
| `timeout` | No | protocol default | Timeout in seconds. Must be `> 0` when provided. |
| `errorMessage` | No | none | Connector-authored failure context (for logs/reporting). |
| `forceSerialization` | No | `false` | Guarantees operations are performed sequentially against one host. |

## Runtime Behavior

- Command is executed on the targeted system through the protocol that the user configured (SSH, WMI, or WinRM), or directly when this system is the machine running MetricsHub: see [Where the Command Runs](../sources/command-line.html#where-the-command-runs).
- The output (_stdout_ and _stderr_) of the command is captured. Result matching is case-insensitive and multiline.
- If regex matches: criterion succeeds.
- If regex does not match: criterion fails.

See below example on how command output is matched with `expectedResult`:

> [!TABS]
>
> - <span class="fa-regular fa-circle-check"></span> Criterion
>
>   ```yaml
>   - type: commandLine
>     commandLine: uname
>     expectedResult: Linux
>   ```
>
> - <span class="fa-solid fa-terminal"></span> Result
>
>   ```text
>   Linux
>   ```
>
>   ✅ The criterion passes because the command output matches `expectedResult: Linux`.

### Executing the command on the agent with `executeLocally`

When `executeLocally` is set to true, the command is not executed on the targeted host, but on the monitoring agent, where MetricsHub is running. This is useful for executing a specific utility to gather information from a system that doesn't have a proper shell (like the `SMCli` utility to connect to old IBM storage systems).

> [!IMPORTANT]
> Indicate clearly in the [documentation](../documentation.html) of the connector and in the `reliesOn` field the prerequisites:
>
> - the binary the command is referring to must be installed on the system where MetricsHub is running;
> - `localCommand` must be configured for the resource, with the username and password that the command sends to the targeted system. `ssh` alone still works in MetricsHub 4.0.00, with a warning, and will not in 5.0.00: see [Commands with executeLocally](../sources/command-line.html#commands-with-executelocally).

With `executeLocally: true`, you can use the following macros in the command line, to specify the targeted system:

| Macro | Description |
|-------|-------------|
| `${HOSTNAME}` or `%{HOSTNAME}` | Will be replaced by the hostname configured with the `localCommand` protocol if any, otherwise by the hostname of the resource. |
| `${USERNAME}` or `%{USERNAME}`| Will be replaced by the username configured with the `localCommand` protocol in the MetricsHub configuration. |
| `${PASSWORD}` or `%{PASSWORD}`| Will be replaced by the password configured with the `localCommand` protocol in the MetricsHub configuration. |

When `localCommand` has no username and the resource also has `ssh`, the three values come from `ssh`.

### Where automatic detection tests `executeLocally`

The command runs on the agent, often with the credentials of the resource in its arguments, which the process list shows. Automatic detection therefore tests a connector that has a criterion with `executeLocally: true` only in these cases:

| Host | Resource | Tested |
| --- | --- | --- |
| Localhost | Any | No: every command already runs there, `executeLocally` has no purpose |
| Remote | `ssh` only, no `host.type` | No: the host may be of many types, and the CLIs of other products would get its password |
| Remote | `host.type` declared | Yes, when `appliesTo` contains this type |
| Remote | `localCommand` configured | Yes, when `appliesTo` contains one of the detected types |

This rule does not apply to a connector that the user names, in `connectors` or in `additionalConnectors`. Unless it is forced, such a connector still goes through the other filters of automatic detection, such as `appliesTo` and the exclusions.

- Before a criterion that sends the credentials, put one that checks that the utility is installed, without credentials (for example `uemcli -version`).
- When the connector applies to a common type such as `Linux`, this check is not enough: on an agent that has the utility, the password of every host of this type would be in its arguments. Set `disableAutoDetection: true`.

### Verifying the Credentials of a Local Command

A command run on the agent that sends the configured credentials to the device can prove them, as an [HTTP criterion](http.html#authentication-check) does: flag it with `authenticationCheck: true`. Its outcome becomes `metricshub.host.up{protocol="localcommand", check="authentication", connector_id="<connector>"}`, without `server.port`, as the command runs on the agent.

```yaml
- type: commandLine
  commandLine: uemcli -d ${HOSTNAME} -u ${USERNAME} -p ${PASSWORD} -sslPolicy accept /sys/general show | more
  executeLocally: true
  expectedResult: Model
  authenticationCheck: true
```

The flag does not change whether the criterion passes. Each time the flagged criterion runs, it gives the value of the series:

| Outcome of the flagged command | `check="authentication"` |
| --- | --- |
| The criterion passes | `1` |
| The command answers and the criterion fails, for example an error message instead of the expected output | `0` |
| No answer: timeout, interrupted command, empty output | no value |

- A vendor CLI often prints its connection errors as it prints a refused password: an unreachable device then gives `0` too. Put a criterion that checks the CLI itself (for example `uemcli -version`) before the flagged one, so that a missing CLI fails the detection before the credentials are sent.
- A command run on the target (without `executeLocally: true`) gives no verdict, even when flagged: the SSH, WMI or WinRM protocol check already reports whether the target accepts the credentials.
- Automatic detection reports no host-level `localcommand` 0 without `connector_id`.
- The other rules of the [HTTP authentication check](http.html#authentication-check) apply: choose a command that a valid account can always run and that leaves nothing on the device, flag one criterion, identity first, and flag a health check when the connector has `healthChecks`.
- The flag on a `commandLine` criterion needs a MetricsHub release that includes [metricshub-community#1944](https://github.com/MetricsHub/metricshub-community/issues/1944). Earlier versions ignore it.

## Recommended Pattern

- Keep detection commands lightweight and deterministic.
- Prefer explicit binary paths when possible (`/usr/bin/uname`) to avoid side effects of `$PATH`.
- Keep the regex specific enough to avoid false positives, but flexible enough to handle future versions of the targeted platform (don't be too strict by expecting a specific version number in the command output).
- Set a timeout for tools that can block (`ipmitool`, vendor CLIs).

## Common Mistakes

- Using a heavy discovery command as detection.
- Using an over-broad regex like `.*` or too restrictive like `version: 3\.5\..*$`.
- Depending on locale-dependent output without normalization.

## Examples

Community example — the `commandLine` criterion of [Linux](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/system/Linux/Linux.yaml), included directly from the connector source:

<!-- MACRO{snippet|id=commandLineCriterion|file=src/main/connector/system/Linux/Linux.yaml} -->
