keywords: toObject, compute, object, json, xml, parse, content type
description: The toObject compute parses a JSON or XML text into an object, that mappings and AWK scripts read by name.

# toObject (Compute)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `toObject` when a source gives JSON or XML as a text: a command that prints JSON, a file, an [`awk` source](../sources/awk.html) that assembles a document. Its result is an [object](../objects.html).

On an `http` source, write `output: object` instead. `toObject` is for the responses that must be repaired as text first, for example to remove a prefix before the JSON.

## Syntax

```yaml
sources:
  pools:
    type: commandLine
    commandLine: /opt/acme/bin/acmecli pool list --json
    computes:
    - type: toObject
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `toObject`. |
| `from` | No | Detected | `json` or `xml`. Without it, a text that starts with `<` is XML, and any other is JSON; an HTML page makes the source fail. |

## Example

With the text:

```json
{ "pools": [ { "id": "p1", "size": 1024 }, { "id": "p2", "size": 2048 } ] }
```

the mapping reads each pool by name:

```yaml
mapping:
  forEachEntryOf: ${source::pools}
  entries: /pools
  entryAs: pool
  attributes:
    id: = pool["id"]
  metrics:
    hw.logical_disk.limit: = pool["size"]
```

How JSON and XML become an object is described in [Make an Object](../objects.html#make-an-object).

## Recommended Pattern

- Write `from` when the format is known: with `from: json`, an XML error message makes the source fail instead of giving an object without the expected members.
- Keep one source with the object, and reference it from every mapping that reads it.

## Common Mistakes

- `toObject` after a table, or after `output: object`: there is no text to parse, and the connector does not load (`TABLE_FEEDS_TEXT`, `OBJECT_FEEDS_TEXT`).
- Expecting an empty object from a text that is not JSON: the source fails. Only a blank text gives an empty object.
