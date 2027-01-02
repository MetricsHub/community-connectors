keywords: object, json, xml, rest api, output object, toObject, toMap, forEachEntryOf, forEach, entries, entryAs, where
description: Read the JSON and XML documents of a REST API as objects, request each of their entries, and map them without turning them into tables.

# Objects: JSON and XML

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

A source ends in a text, a table or an **object**: the maps, lists and values of a JSON or XML document, parsed once. A connector reads an object by name, member by member, and never by column number. Use objects for every new connector that reads a REST API.

```yaml
monitors:
  physical_disk:
    simple:
      sources:
        systems:
          type: http
          path: /api/systems
          output: object
        details:
          type: http
          path: ${= server["uri"]}/storage
          output: object
          forEach:
            in: ${source::systems}
            entries: /members
            entryAs: server
      mapping:
        forEachEntryOf: ${source::details}
        entries: /value/disks
        entryAs: disk
        where: = disk["state"] != "Absent"
        attributes:
          id: = disk["serialNumber"]
          name: = disk["model"] " (" disk["bay"] ")"
          hw.parent.type: enclosure
          hw.parent.id: = parents[1]["entry"]["id"]
        metrics:
          hw.status{hw.type="physical_disk"}: = translate("DiskStatus", disk["health"])
          hw.physical_disk.size: = disk["capacityBytes"]
```

| Need | Write |
| --- | --- |
| Get an object from a REST API | [`output: object`](#make-an-object) on the `http` source |
| Get an object from another text (a command that prints JSON, a file) | [`toObject`](computes/to-object.html) |
| Create one monitor per element of a list | [`forEachEntryOf`](#map-the-entries-foreachentryof) in the mapping |
| Send one request per element of a list | [`forEach`](#run-a-source-for-each-entry-foreach) on the source |
| Find an entry by its id, without a join | [`toMap`](computes/to-map.html) |
| Read one value (a token, a version) | Its name in AWK: `= login["token"]` |

## Make an Object

- `output: object` on an [`http`](sources/http.html) source parses the body of the response. It needs `resultContent: body`, the default.
- The [`toObject`](computes/to-object.html) compute parses a text.
- The [`toMap`](computes/to-map.html) compute makes an object whose members are the rows of a table, or the entries of an object, by key.

The document decides what the object is:

- **JSON** is taken as it is. Names are case-sensitive, and `null` is kept as a member without a value.
- **XML** is a map with one member, the root element: `<disks><disk id="1"/></disks>` is read `doc["disks"]["disk"]["@id"]`.
  - an attribute is a member named `@name`, and the namespace declarations (`xmlns`) are left out; a prefix stays in the name (`soap:Body`);
  - an element that holds only text is that text, and an empty element is `null`;
  - the text of an element that also has attributes or children is its member `#text`;
  - several siblings of one name are a list, **a single one is not**: read them with [`entries`](#the-path-of-the-entries-entries), which gives one entry per element in both cases.
- **An empty body** makes an `http` source with `output: object` fail, and so does an HTML page, such as the error page of a busy device: neither says that there is nothing left to monitor. In `toObject`, a blank text is an empty object, which has no entry.
- **Anything else** (bad syntax, text after the document, a lone value such as `"ok"`) makes the source fail too. The error gives the format and the position in the document, never its content. An external entity is never read.

## Read an Object in AWK

An object is read by the name of its source, like any other [connector value](references-and-expressions.html#connector-values-in-awk): in the `=` values and the `where` of a mapping, its `prepare` script, and the `awk` sources and computes that run after it. Maps are arrays indexed by name, lists are arrays indexed from 0:

```yaml
= version["currentVersion"]
= chassis["Status"]["Health"]
= length(chassis["Processors"])
= chassis["Links"]["Chassis"][0]["@odata.id"]
```

- **A missing member** and a `null` are empty. Reading never fails, at any depth. As in any AWK array, reading a member creates it: test `"k" in entry` before reading `entry["k"]`.
- **A boolean** is 1 or 0: `'= disk["present"] ? "yes" : "no"'`, in quotes, as any YAML value that holds a colon and a space.
- **A number** is written with the digits of the document (`7.10`, `1E+3`). The result of a division has at most 15 significant digits when it is the whole value. Inside a longer text, and in the `print` of a script, it may have 34: write `sprintf("%.2f", disk["sizeGb"] / 3) " GB"`.
- **A member is a container or a value.** Using a list or a map as a text fails, and so does a subscript on a text: the expression has no value, the script fails. `isarray(x)` tells them apart.
- An `awk` compute that follows an object reads it as the array `input`, in its `BEGIN` block: `BEGIN { print input["sessionID"] }` ends a login source in its token. Its other rules run once, on an empty line.

`${source::...}` of an object can't be written inside a text (`OBJECT_INTERPOLATED`): read the object by its name, or end its source in a text.

## The Path of the Entries: `entries`

`entries` says where the entries are, in a `forEachEntryOf` mapping, a `forEach` and a `toMap`. It starts at the root, with `/` between names.

| Path | Entries |
| --- | --- |
| none, or `/` | The elements of the root when it is a list, the root itself when it is a map. |
| `/members` | The elements of `members`. |
| `/members/disks` | The disks of every member: a list is always crossed, and never written. |
| `/outConfigs/*` | Every member of the map `outConfigs`, whatever its name. |
| `/a~1b` | The member `a/b`. `~1` is a `/`, and `~0` is a `~`. |

- A map or a value at the end of the path is one entry, and a list gives one entry per element. An API that returns an object instead of a list of one element needs nothing special.
- A missing member, a `null` and an empty list give no entry.
- `*` applies to maps only. It is not needed on a list.

## The Entry: `entryAs`, `entryKey`, `entryPath` and `parents`

For each entry, the expressions have these variables:

| Name | Value |
| --- | --- |
| `entry`, or the name that `entryAs` gives | The entry. |
| `entryKey` | Its name in the map that holds it, or its index in its list, from 0. |
| `entryPath` | Where it is in the document: `/members[0]/disks[1]`. |
| `parents` | The maps that hold the entry, from the closest to the root: `parents[0]["id"]`. |

- A parent comes **without the member that leads to the entries**: `parents[0]` of a disk has the `id` and the `name` of its enclosure, and not its `disks`. A parent that a `*` goes through keeps only its texts, numbers and booleans.
- Lists don't count: in `/members/disks`, `parents[0]` is the member, `parents[1]` the root.
- `entryAs` hides a source of the same name. Name the entry after what it is (`disk`, `psu`). A name that AWK uses, such as `system` or `index`, is rejected.
- An expression uses the entry either as an array or as a value. When a list mixes maps and texts, select one kind with `where: = isarray(entry)`.

## Map the Entries: `forEachEntryOf`

`forEachEntryOf` is for an object what [`forEachRowOf`](mapping-metrics-semconv.html#foreachrowof) is for a table: the mapping is evaluated on each entry, one monitor instance per entry.

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `forEachEntryOf` | Yes | None | The reference of a source that ends in an object. |
| `entries` | No | The root | [The path of the entries](#the-path-of-the-entries-entries). |
| `entryAs` | No | `entry` | The name of the entry. |
| `where` | No | None | An expression: the mapping skips the entries for which it is false. Also available with `forEachRowOf`. |

- Every value that reads the entry is an expression: `= disk["id"]`. A column outside an expression (`$1`) is rejected (`COLUMN_IN_ENTRY_MAPPING`).
- The other sources of the job are read by name as usual: `= serials[disk["id"]]` reads an object that a [`toMap`](computes/to-map.html) made.
- An entry whose `id`, or another attribute of the `keys`, is empty creates no monitor.
- `where` must give a value. When it has none on an entry (a function that cannot answer), that entry is skipped with a `WARN`, and the run removes no instance. Don't filter on a state or a value: see [Build Instances from an Inventory](design-principles.html#9-build-instances-from-an-inventory).

### Translate a Value

`translate` applies a translation table of the connector in any mapping expression, as the [translate](computes/translate.html) compute does on a column: `= translate("DiskStatus", disk["health"])`.

- The keys are not case-sensitive, and the `default` of the table translates any other value. Without a `default`, an unknown value gives no value: the metric is not collected.
- A boolean is looked up as `true` or `false`, then as `1` or `0`.
- A missing member and a `null` are the empty text: add a `""` key when they mean something. In a table made by `json2Table`, a `null` is the text `NULL`.

## Run a Source for Each Entry: `forEach`

`forEach` runs a source once per entry of an object, or once per row of a table. It replaces [`executeForEachEntryOf`](sources/index.html#fan-out-with-executeforeachentryof), which still works on tables. A source has one or the other.

```yaml
details:
  type: http
  path: ${= server["uri"]}?expand=${= esc("url", server["name"])}
  output: object
  forEach:
    in: ${source::systems}
    entries: /members
    entryAs: server
    where: = server["kind"] == "server"
```

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `in` | Yes | None | The reference of a source that ends in an object or a table. |
| `entries` | No | The root | [The path of the entries](#the-path-of-the-entries-entries), on an object only. |
| `entryAs` | No | `entry` | The name of the entry. |
| `where` | No | None | An expression: only the entries for which it is true run. |
| `concatMethod` | No | `list` | How the results are combined, see [executeForEachEntryOf](sources/index.html#fan-out-with-executeforeachentryof). Only `list` when each entry gives an object. |
| `sleep` | No | None | Milliseconds to pause after each entry. |
| `maxParallel` | No | None (one entry at a time) | Maximum number of entries executed concurrently. |
| `computes` | No | None | Computes run on the result of each entry, before the results are combined. |

### `${= ... }` in the Fields

`${= expression }` inside a field of the source is replaced by the value of the expression for the entry. A field that is one expression may be written `= expression`. On the row of a table, the expression reads `$1` or `entry[0]`.

- An expression goes in the fields of the source that take a `${source::...}` reference (`url`, `path`, `header`, `body`, `commandLine`, `query`...), and in `concatStart` and `concatEnd`. Anywhere else, and in a source without `forEach`, it is rejected (`INVALID_ENTRIES`).
- In a source with `forEach`, such a field that starts with `=` is always an expression, unless it is `=` alone: write `exclude: "[=] 0$"` for the regular expression `= 0$`.
- In an `awk` source, and in the `awk` computes of the `forEach`, read the entry by its name in the script. The `variables` and the other computes take no expression.
- An expression holds no reference and no macro. Write them next to it: `${source::beforeAll.base}/${= server["id"]}`.
- An expression cannot complete a name: `${source::${= x }}`, `${P${= x }}` and `%{${= x }}` are rejected (`INVALID_EXPRESSION`).
- **Values are safe from replacement.** What the device answers is never read as a reference or as a macro. Escape it for the place where it goes with `esc("url", value)`, `esc("json", value)`, `esc("bash", value)`...
- **A value that is missing or `null` fails the entry**, so that no request is sent to a truncated URL. So does `esc("url", server["name"])`. Write `${= server["name"] ""}` to accept an empty text, or leave the entry out with `where`. Inside a longer expression (`"n=" server["name"]`), it is the empty text, as anywhere in AWK.
- A boolean alone, or escaped, is written `true` or `false`. Inside a longer expression, it is 1 or 0.
- `$1` outside an expression is not replaced, and `$$` stays as it is: write `awk '{ print $1 }'` in a `commandLine`, without doubling the `$`. In a `url` or a `path`, `$1` is rejected.

### The Answers

When each entry gives an object, the source gives a list with one element per entry that ran, in order:

```json
[
  {
    "entry": { "id": "s1", "uri": "/api/systems/1" },
    "parents": [ { "count": 2 } ],
    "value": { "disks": [ { "serialNumber": "A1" } ] }
  }
]
```

| Member | Value |
| --- | --- |
| `entry` | The entry that the request was made for, or the row, as a list of cells. |
| `parents` | Its `parents`. Not there when it has none. |
| `value` | The object that the source gave for it. |

`entries: /value/disks` then reads the disks of every answer. `parents[0]` is the answer of the device, and `parents[1]["entry"]` the server that the request was made for.

**When a request fails**, the source fails. With [`continueOnFailure: true`](sources/index.html#continueonfailure), the entry stays in the list without `value`, and the jobs that read it remove no instance. So:

- iterate `/value/...` to read what the devices answered;
- iterate the answers themselves (no `entries`) and read `entry["entry"]` to keep a monitor whose own request failed: its metrics have no value;
- write `where: = "value" in entry` to skip the failed ones in the next `forEach`.

## Turn an Object into a Text or a Table

An object is converted only where the connector says so:

- [`toText`](computes/to-text.html) writes it as one line of JSON;
- [`json2Table`](computes/json2table.html) and [`json2List`](computes/json2list.html) read it as they read a JSON text. Use `json2Table` when several lists of different shapes end in one table, with a [`tableUnion`](sources/table-union.html).

Everything else that reads a table or a text refuses an object when the connector loads. See [Strict Content Types](design-principles.html#strict-content-types).

## From `json2Table` to Objects

| Before | After |
| --- | --- |
| `http`, then `json2Table` with a list of `properties`, then `$2`, `$5`... in the mapping | `output: object`, `forEachEntryOf`, and `= disk["serial"]` |
| A property such as `../../id` | `parents[1]["id"]` |
| A source that keeps the JSON text, and a `copy` with its own `json2Table` in each monitor | One source with `output: object`, that each mapping references |
| `executeForEachEntryOf` with `json_array_extended`, then `json2Table` with `/value/...` and `../../entry` | `forEach`, then `entries: /value/...` and `parents` |
| `tableJoin` to add the columns of another document | `toMap` on the other source, and `= serials[disk["id"]]` |
| `keepOnlyMatchingLines` on a column | `where` |
| `translate` on a column | `translate("Table", value)` |
| `duplicateColumn`, `append`, `multiply`... | The expression of the value |
| A `json2List` and an `awk` to get a token | `output: object`, and `BEGIN { print input["token"] }` |

Two differences to check in a conversion:

- `json2Table` finds a property whatever its case. An object is case-sensitive.
- `json2Table` writes `NULL`, `TRUE` and `FALSE`. An object gives the empty text, 1 and 0: review the translation tables and the comparisons.

## Community Examples

- [Redfish](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/Redfish/Redfish.yaml): links followed from collection to collection, with `parents` to find the system of each component
