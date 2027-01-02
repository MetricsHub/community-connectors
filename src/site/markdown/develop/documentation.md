keywords: connector documentation, information, markdown, description, reference page
description: How to document a connector: the Markdown file and the short description that become its page in the connector reference.

# Connector Documentation

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

Each connector is documented in a Markdown file with the name of the connector, next to its YAML file:

```text
src/main/connector/hardware/ExampleArrayREST/
  ExampleArrayREST.yaml
  ExampleArrayREST.md
```

The YAML file only contains the short description, in `connector.information`:

```yaml
connector:
  displayName: Example Array (REST)
  information: "Monitor Example X100 and X200 storage arrays through their REST API: controllers, disks, volumes, power supplies and temperatures."
```

`ExampleArrayREST.md` contains the documentation:

```markdown
The **Example Array (REST)** connector monitors the [Example X-Series](https://www.example.com/x-series) storage arrays...

## What is monitored on the array

- **Physical disks**: failed and predicted-to-fail disks...
```

| Part | Used for |
| --- | --- |
| `connector.information` | Meta description of the page (what search engines show), list of connectors in the MetricsHub web interface, `ListConnectors` tool of the MCP server |
| Markdown text above the first `##` heading | Introduction, right below the title of the page |
| Markdown `##` sections | Body of the page, above the generated sections |

The rest of the page is generated from the YAML file: title, platforms, operating systems, protocols, variables, `sudo` commands, configuration examples, activation criteria, metrics and attributes, and tools. **Do not repeat what is generated.** Write what the YAML does not tell the user.

## Short Description

- One sentence of 90 to 170 characters, on one line, in plain text, between double quotes (a colon breaks an unquoted YAML value).
- Starts with a verb (*Monitor...*), names the product with the words users search for, the interface, and what is monitored.
- Unique: two connectors for the same product must be told apart by their description.

## Document

Write for an administrator who has the product, does not know MetricsHub, and wonders: *does it cover my system, what will I see, what must I prepare, what can go wrong?* Answer these questions, in 150 to 400 words. A simple connector for an old utility needs fewer: never pad.

1. **Introduction**, one or two short paragraphs without heading: what the product is, what the connector does and through which interface. It must make sense when quoted alone. Mention the former or usual names of the product, if any.
2. **What is monitored**: the components, in the user's words, with the problems that are detected (*a failed disk, a degraded RAID set, a port that goes down*). No metric or attribute names. State what is notably **not** covered.
3. **Supported systems**: models, generations, versions, operating systems, and where the limits are.
4. **How to prepare the system**: the service, agent, utility or API to install or enable, the port, the account and the *minimum* privileges, as steps when there are several. Give the command that proves it works, if there is one. For a connector that uses `executeLocally: true`: the utility to install on the machine running MetricsHub, and the [`localCommand` protocol to configure](sources/command-line.html#commands-with-executelocally) with its username and password.
5. **Which connector to use**, when several connectors cover the same product: which one, and why.
6. **Limits and troubleshooting**: real, specific cases only.

Only the introduction and *what is monitored* are always needed. Name the product in the headings (*Prepare the iDRAC*, *Which PowerEdge servers are supported?*): a page must not read like the page of another connector with the name replaced.

## Rules

- **Only write what is true.** The connector itself is the reference for what is monitored; the documentation of the vendor is the reference for the product. When a privilege or a version cannot be established, say what the connector does (*it only reads `/redfish/v1`*), not a guess.
- Plain, factual English: no marketing (*powerful*, *seamless*, *comprehensive*), no filler.
- Do not copy the text of the vendor or of another monitoring tool.
- Headings: `##` and `###` only. Not the ones that are generated: *Target*, *Prerequisites*, *Examples*, *Connector Activation Criteria*, *Metrics*, *Tools*.
- No title and no front matter: the file starts with the introduction.
- No HTML, no image, no bare URL: `[text](https://...)`.
- Link to the Markdown file of another connector with a relative path: `[Linux System](../../system/Linux/Linux.md)`. The link is adapted to each documentation site.
- Tables, lists, code spans and fenced code blocks (with their language) are supported.

The build checks the format, not the contents: review it like the rest of the connector.
