keywords: references, expressions, source reference, translation reference, protocol reference, mapping expression, awk variables, awk review checklist, rate, fakeCounter, regular expression, regex
description: Complete reference syntax for source/file/translation/constants/protocol expressions used in MetricsHub connector YAML, mapping expressions (`= ...`), connector values in AWK, the AWK review checklist, and regular expressions.

# References and Expressions

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

Connectors use references to wire data across sections and runtime contexts.

## When References Are Resolved

| Family | Syntax | Resolved |
| --- | --- | --- |
| Load-time substitutions | `${constant::}`, `${var::}` | Inlined once, when the connector is parsed and loaded. |
| Job-time references | `${source::}`, `${file::}`, `${translation::}`, `$1`/`$2` column refs, `${attribute::}`, `${protocol::}`, `${resource.attribute::}` | Evaluated during job execution — e.g. `${source::...}` yields the referenced source's current output for that cycle. Relative `${source::}` paths are normalized to their absolute form at load time. |
| No reference | An AWK script or a mapping expression (`= ...`) | MetricsHub replaces no `${source::}`, `${attribute::}`, `${constant::}` or other reference written there: both read the constants, connector variables and sources by name, see [Connector Values in AWK](#connector-values-in-awk). A `${file::}` written in a script does not give the text of the file: inside a script that is an embedded file, it stays as text; anywhere in an inline script, it makes MetricsHub run that file as the whole script instead of the inline text. Give the script a `${source::}`, `${attribute::}`, `${file::}` or other value through its `variables`, see [Compilation](sources/awk.html#compilation). |
| Runtime credential macros | `%{USERNAME}`, `%{PASSWORD}`, `%{BASIC_AUTH_BASE64}`, ... | At execution time, per request, from the resource's configured credentials. |

## Source References

Use `${source::...}` to reference a source output table.

```yaml
leftTable: ${source::ports}
rightTable: ${source::aliases}
```

A source is read by a `${source::...}` reference everywhere in a connector, the `forEachRowOf` of a mapping and the `input` of its `prepare` included. Only AWK reads a source by its bare name: an `=` value, the `prepare` script of a mapping, an `awk` source or compute (see [Connector Values in AWK](#connector-values-in-awk)). A bare name in `forEachRowOf` or in `prepare.input` does not load (`NOT_A_REFERENCE`).

A reference that is the whole value of a source field (`leftTable`, `tables`, `texts`, the `forEachRowOf` of a mapping, ...) reads that source as it is. A reference inside a string field (`url`, `header`, `commandLine`, a compute `value`, a mapping attribute, ...) is replaced by the text of the source: it must reference a text, and a table there is rejected when the connector loads. A mapping value that is exactly one reference is the text of that source as is (see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping)). A reference to a source the connector does not have is rejected too. See [Strict Content Types](design-principles.html#strict-content-types).

### Relative vs Absolute

- Inside a job (`discovery`, `collect` or `simple`), reference a source of the same job by its name: `${source::ports}`, in the sources and in the `mapping` of the job. The same goes for a source of `beforeAll` read in `beforeAll`, of `afterAll` read in `afterAll`, and of a tool read in that tool. MetricsHub makes such a short reference absolute when it loads the connector.
- Write the absolute path only to read a source of another job or section: `${source::monitors.network.discovery.sources.ports}` from the `collect` job or from another monitor, `${source::beforeAll.inventory}` from a monitor job.

## Column and Entry References

In a mapping expression (`= ...`), column references are positional and 1-based:

```yaml
attributes:
  id: = $1
  name: = $2
```

These positions refer to the current table shape at that pipeline stage.

- `$1` = first column of the current row
- `$2` = second column of the current row
- `$3` = third column of the current row

If computes add, remove, or reorder columns, these references must be updated accordingly.

The example below shows a row as a table:

> [!TABS]
>
> - <span class="fa-solid fa-table-list"></span> Table
>
>   | $1 | $2 | $3 |
>   | --- | --- | --- |
>   | disk01 | SSD | ok |
>
>   In this row, `$1` is `disk01`, `$2` is `SSD`, and `$3` is `ok`.

## File References

Use `${file::<relative-path>}` for embedded scripts/files in connector folder.

```yaml
script: ${file::fan-info.awk}
commandLine: /bin/sh ${file::collector.sh}
```

## Translation References

Use `${translation::<tableName>}` with `translate`/`arrayTranslate`/`perBitTranslation`.

```yaml
translationTable: ${translation::SensorStatusTable}
```

## Constant References

Use `${constant::<constantName>}` for reusable literal values.

```yaml
hw.parent.id: ${constant::_DEVICE_ID}
```

Not inside a `= ...` expression or an AWK script: write the name of the constant there (see [Connector Values in AWK](#connector-values-in-awk)).

## Connector Variable References

Use `${var::<variableName>}` for user-configurable values declared under `connector.variables` (each with a `description` and a `defaultValue`):

```yaml
commandLine: /usr/bin/ps -e -o comm,args | grep -E "${var::matchName}"
```

Variables are substituted at connector load time, from the `defaultValue` or from the user's `additionalConnectors` configuration. Always declare a `defaultValue`: with neither a default nor a configured value, the literal `${var::name}` survives unresolved. Not inside a `= ...` expression or an AWK script: write the name of the variable there (see [Connector Values in AWK](#connector-values-in-awk)). See [Reuse and Configuration](reuse-and-configuration.html) for declaration and configuration details.

## Protocol and Resource Attribute References

```yaml
value: ${protocol::jmx.port}
header: "Authorization: Bearer ${resource.attribute::api.token}"
```

- `${protocol::<type>.<property>}` accesses configured protocol data.
- `${resource.attribute::<key>}` accesses host/resource-level attributes.

The `<type>` is the protocol of the host's configuration: `snmp` for SNMP v1/v2c, `snmpv3` for SNMPv3, `http`, `jdbc`, `wmi`... A `${protocol::...}` reference that does not resolve (unknown property, protocol not configured for the host, value not set) is left as is, and the agent logs a warning naming it. The source runs with the literal reference, and fails or not on its own.

A failed source quotes its request (command line, URL, query) in the agent's log and in the answer of a [tool](tools.html), with these references already replaced. Put a credential in a request with the runtime credential macros (`%{...}`, below), replaced only when the request is sent: the error shows `%{PASSWORD}`, not the password. A credential from `${protocol::...}` belongs in the `variables` of an AWK script, which no error quotes.

## Mono-Instance Attribute References

Use `${attribute::<key>}` in mono-instance contexts: `monoInstance` collect jobs run once per discovered instance, and this reference injects that instance's attributes (as mapped during discovery) into the source. See [Monitors and Jobs](monitors-and-jobs.html).

```yaml
commandLine: /bin/sh ${file::detail.sh} ${attribute::id}
```

An attribute comes from the monitored host and may hold spaces or quotes, like a file or process name. Escape it for the syntax around it with the same `esc(TYPE)::` prefix as the credential macros, `${esc(TYPE)::attribute::<key>}`, which also applies to `${esc(TYPE)::resource.attribute::<key>}` and to the tool parameters, `${esc(TYPE)::param::<name>}`:

```yaml
commandLine: /bin/sh ${file::detail.sh} '${esc(bash)::attribute::id}'
query: SELECT Name FROM Win32_Service WHERE Name = '${esc(wql)::attribute::name}'
```

Each type escapes the inside of a string of its syntax, the quotes being written in the connector (see the table under Credential Macros below): `bash` is for the inside of single quotes, `'${esc(bash)::attribute::id}'`, where the shell expands nothing. The value then stays one word, but the command receiving it still reads it: an attribute starting with `-` (a file named `-rf`) would be an option, so write `--` before a positional value where the command supports it (`rm -- '${esc(bash)::attribute::path}'`), and never pass a value to a command that runs it as code (`eval`, `sh -c`, `find -exec`...). A value that would form a credential macro (`%{...}`) with the text around it is not inserted.

## Mapping Expressions

A mapping value (under `attributes`, `metrics`, `conditionalCollection` and `legacyTextParameters`) is a text or an expression:

- A value that starts with `=` is one AWK expression, evaluated for each row of the table that [`forEachRowOf`](mapping-metrics-semconv.html#foreachrowof) references, or once in a mapping without `forEachRowOf` (see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping)).
- Any other value is a text, used as written. The references it holds (`${source::...}`, `${constant::...}`, `${var::...}`, `${attribute::...}`) are replaced.

```yaml
mapping:
  forEachRowOf: ${source::adapters}
  attributes:
    id: = $1
    name: = $2 " (" $3 ")"
    info: '= "Adapter: " $2'
    hw.parent.type: enclosure
  metrics:
    hw.network.bandwidth.limit: = megaBit2Byte($4)
    hw.network.io{direction="receive"}: = fakeCounter($5, "in") * 1024
```

- A value that holds `: ` must be quoted in YAML. Single quotes are simplest: `name: '= "Switch: " $1'`.
- The mapping functions (`megaBit2Bit`, `percent2Ratio`, `lookup`, `rate`, `fakeCounter`...) are functions of the expression, and can sit inside a larger one. Their names are case-sensitive, and their text arguments are written in double quotes.
- A value has no value when a function cannot answer, the arithmetic meets an unassigned name or a text that is not a number, or the result is not a finite number. A number is written as `print` writes it in a script: an integer without decimals, any other number with 15 significant digits. A key attribute without a value skips the row, a metric without a value is not collected, and a `conditionalCollection` entry without a value is empty.
- The values and rows of one table share the AWK global variables: a name that one value assigns, the later values and rows read.
- The variables and the arrays that the [`prepare`](mapping-metrics-semconv.html#prepare) script of the mapping leaves are names an expression reads: `= name`, `= temp[$1]`. The script runs once, before any value.
- MetricsHub compiles the expressions when it loads the connector, but a connector with an expression that does not compile still loads. Such an expression has no value, and a WARN in the log says so, once per run of the job. The review checks them: see the [AWK Review Checklist](#awk-review-checklist).

### One Record per Row

A row is one AWK record for all the expressions of the mapping, as a line is for the statements of a script: `$1`, `$2`... are its cells and `NF` their count. A field that an expression changes (`sub()`, `gsub()`, `$n = ...`) is what the later expressions of the row read, in every section. The next row starts from its own cells.

The expressions of a row run in this order: `attributes`, `conditionalCollection`, `metrics`, then `legacyTextParameters`, and within a section, the keys in alphabetical order, case ignored.

```yaml
mapping:
  forEachRowOf: ${source::disks}
  attributes:
    id: '= gsub(/"/, "", $1) ? $1 : $1'  # removes the quotes from the cell
    name: = "Disk " $1                   # runs after id: the cell without its quotes
```

### Legacy Syntax

The earlier syntax of the mapping values is deprecated, and the next version of MetricsHub refuses it: a column alone (`$3`) or in a text (`cpu $1`), `${awk::...}`, a mapping function without `=` (`rate($3)`), and `$index`. `ConnectorLibraryIT` refuses it in this library, and names the file, the location and the expression to write.

| Legacy value | Expression |
| --- | --- |
| `$3` | `= $3` |
| `cpu $1` | `= "cpu " $1` |
| `$3/$1` | `= $3 "/" $1` |
| `${awk::sprintf("%s (%s)", $1, $2)}` | `= $1 " (" $2 ")"` |
| `${awk::$1 * ${constant::BLOCK_SIZE}}` | `= $1 * BLOCK_SIZE` |
| `rate($3)` | `= rate($3)` |
| `megabit2byte($4)` | `= megaBit2Byte($4)` |
| `lookup("disk_controller", id, "controller_number", $3)` | `= lookup("disk_controller", "id", "controller_number", $3)` |
| `$index` | No equivalent |

The other mapping functions (`fakeCounter`, `accumulate`, `percent2Ratio`, `boolean`, `legacyLedStatus`...) take `=` the same way. A text that starts with `=` is written `= "=text"`.

An expression differs from the legacy syntax on purpose:

- A number is written as an integer without `.0` when it is integral, otherwise with 15 significant digits, as `print` writes it.
- A function that cannot answer leaves the key out instead of giving an empty text: the metric is not collected, and a `conditionalCollection` entry is empty.
- Arithmetic on a text that is not a number gives no value instead of `0`.
- NaN and Infinity are never stored.

## Connector Values in AWK

The constants, the connector variables (`connector.variables`) and the sources of the job are AWK variables. Mapping expressions and every AWK script (`awk` sources and computes, the [`prepare`](mapping-metrics-semconv.html#prepare) script of a mapping) read them by their name, without `${...}` and without a `variables` entry:

```yaml
constants:
  BLOCK_SIZE: 512
monitors:
  disk:
    simple:
      sources:
        vendor:
          type: commandLine
          commandLine: /opt/acme/bin/acmecli vendor
        disks:
          type: commandLine
          commandLine: /opt/acme/bin/acmecli disk list
          computes:
          - type: awk
            output: table
            script: |
              { print $1, $2 * BLOCK_SIZE }
      mapping:
        forEachRowOf: ${source::disks}
        attributes:
          id: = $1
          vendor: = vendor
```

The name is for AWK only: `forEachRowOf` takes the reference `${source::disks}`, and the expression reads the text source by its name, `vendor`.

- A name must be an AWK identifier. A text source is its text without its final line feeds. A table source is an array of rows, `name[row][column]` with zero-based indexes, as a source reference in `variables` gives it: `length(name)` is its row count. An [object](objects.html#read-an-object-in-awk) is its maps and lists: `systems["Members"][0]["name"]`, see also [Keyed Sources](#keyed-sources).
- A script sees only the sources that ran before it in this run of the job. A mapping, in its expressions and in its `prepare` script, sees every source of its job. Reading a source by its name does not change the order in which the sources run, except in the expressions of a `forEach` and of a `toMap`, see [Scripts and Sources](#scripts-and-sources).
- When two of them share a name, a source wins over a connector variable, which wins over a constant. An explicit `variables` entry of the script wins over all of them.
- A constant whose value holds a reference (`${source::...}`, `${attribute::...}`) gives the reference as written: AWK does not resolve it. A constant that names an embedded file (`${file::...}`) is not a variable.
- A script variable that has the name of a connector value starts with that value.

### Keyed Sources

A source that ends in a [`toMap`](computes/to-map.html) is a map in AWK, keyed by the cells of some columns (or by a member of the entries of an [object](objects.html)), instead of an array of rows. AWK reads it with its own syntax for arrays:

```yaml
sources:
  status:
    # Variable_name;Value: Uptime;86400, Threads_connected;12, ...
    type: sql
    query: SHOW GLOBAL STATUS
    computes:
    - type: toMap
      keyColumns: [ 1 ]
  stats:
    # role;name;value: master;CACHE_SIZE;1024, master;CACHE_HITS;90, ...
    type: sql
    query: SELECT role, name, value FROM cache_statistics
    computes:
    - type: toMap
      keyColumns: [ 1, 2 ]
```

| Syntax | Reads |
| --- | --- |
| `status["Uptime"]` | The element of the key `Uptime`. |
| `stats["master", "CACHE_SIZE"]` | The element of a key of two columns, `master` and `CACHE_SIZE`. |
| `("Wsrep_ready" in status)`, `(("master", "STATE") in stats)` | `1` when the key exists, `0` otherwise. |
| `for (k in stats)` | Each key, in no order to rely on. `split(k, parts, SUBSEP)` gives the cells of a key of several columns: `parts[1]` is `master`, `parts[2]` is `CACHE_SIZE`. |
| `length(status)` | The number of keys. |

- **The element.** When the table has exactly one column besides the key columns, the element is the cell of that column: `status["Uptime"]` is `86400`. Otherwise, the element is the row, indexed from 0 as the rows of a table source are, key columns included: with the rows `disk1;SSD;500` and `keyColumns: [ 1 ]`, `disks["disk1"][1]` is `SSD` and `disks["disk1"][2]` is `500`. The key replaces the row number.
- **Numbers.** A cell is a number when it looks like one, as a field of an input line: `= status["Uptime"] / 60` computes, and `= stats["master", "CACHE_HITS"] / stats["master", "CACHE_READS"]` gives a ratio. A key is a text: a number subscript reads the key it writes, `serials[5 * 2]` the key `10`.
- **A missing key** is the empty text, as any AWK element never set, and so is a cell of the row of a missing key (`disks["disk9"][1]`). In a mapping value, arithmetic on it gives no value: `= status["Uptim"] / 60` is not collected. As the whole value, `= status["Uptim"]` is the empty text: an attribute is empty, and a number metric is not collected, with a `Cannot parse` WARN in the log at each run. In a `prepare` script and in an `awk` source or compute, a missing key counts as 0 in arithmetic, like any variable never set.
- **Reading creates the key.** Reading an element that does not exist creates it, empty, as in any AWK program: an `in` test, `length` or `for (k in ...)` that comes later finds it. The `prepare` script and the values of a mapping share their variables for the whole table, so test an optional key with `in` before reading it, and give the default value yourself:

  ```yaml
  attributes:
    galera.state: '= ("Wsrep_ready" in status) ? status["Wsrep_ready"] : "OFF"'
  ```

- **The source ends in an object.** What reads a table (`forEachRowOf`, a `tableJoin`) no longer can: make the map in a `copy` when the table is needed too, see [toMap](computes/to-map.html#recommended-pattern).

## AWK Review Checklist

MetricsHub does not check the AWK code of a connector when it loads it. The review of every mapping expression and every AWK script checks the items below. A broken rule rarely stops the connector: most give a wrong or empty value, with no error.

### Expressions

- **A value for every key.** A key without a value (`name:` and nothing after it) is neither a text nor an expression, and the mapping of the job fails on it. Write a text, or `=` and an expression, or remove the key.
- **An expression that compiles.** An expression that does not compile has no value on any row. Look for a syntax error, a misspelled function (names are case-sensitive), a wrong number of arguments, or a command or a file, which the [sandbox](sources/awk.html#sandbox) refuses. A plain text with no mapping syntax is written without `=`, and a text that starts with `=` is written `= "=text"`.

  ```yaml
  # Wrong: an unknown function, no value
  hw.cpu.speed: = megahertz2Hertz($4)
  # Right
  hw.cpu.speed: = megaHertz2Hertz($4)
  ```

- **Monitor functions under `metrics` only.** `rate`, `fakeCounter`, `accumulate` and `legacyLedStatus` read or write the monitor. Under `attributes`, `conditionalCollection` or `legacyTextParameters`, they have no value, so the whole value has none, and a WARN in the log says so.
- **Names, not references.** An expression that holds a reference (`${source::...}`, `${constant::...}`, `${var::...}`...) has no value: MetricsHub replaces none there. Write the name of the constant, the connector variable or the source.

  ```yaml
  # Wrong: no value
  name: = ${source::model} " " $2
  # Right
  name: = model " " $2
  ```

- **Only known names.** A name in an expression is a constant, a connector variable, a source of the job, an AWK special variable (`NF`, `NR`, `RSTART`...), a name that a value of the mapping assigns (this value or another, for example the array that `split` fills), or a name that the `prepare` script of the mapping sets. Any other name is an empty AWK variable: as a text it is empty, and in arithmetic the value has none, with no WARN. So is a source of another job (a collect does not read the sources of its discovery) or of `beforeAll`, and a key of the mapping (`= name` does not read the `name` attribute). Check the spelling, or write a text in quotes.

  ```yaml
  # Wrong: a typo gives an empty model, and blockSize leaves the size without a value
  model: = diskModle
  hw.physical_disk.size: = $3 * blockSize
  # Right: the text source diskModel and the constant BLOCK_SIZE
  model: = diskModel
  hw.physical_disk.size: = $3 * BLOCK_SIZE
  ```

- **A keyed source read by its key.** A source that ends in a [`toMap`](computes/to-map.html) is a map: `disks[0][1]` reads the key `0`, not the first row, and `length(disks)` counts the keys, not the rows. Read it by key, `disks["disk1"][1]`, or remove the `toMap`.
- **The members of an object as the document writes them.** Names are case-sensitive, a boolean is 1 or 0, and a `null` is empty: `= disk["state"] == "NULL"` is never true. A list read by name in XML is a list only when it has several elements: read it with `entries` (see [Objects](objects.html)).
- **An optional key tested with `in`.** A key that the device may not report (a status variable of a feature that is off, an entity without statistics) is tested before it is read: read alone, it gives an empty attribute, or a number metric that is not collected, with a WARN at each run, and it creates the key that a later `in` test finds (see [Keyed Sources](#keyed-sources)).

  ```yaml
  # Wrong: an empty attribute when the server does not report Wsrep_ready
  galera.state: = status["Wsrep_ready"]
  # Right
  galera.state: '= ("Wsrep_ready" in status) ? status["Wsrep_ready"] : "OFF"'
  ```

### Names

- **No reserved name.** Name no constant or connector variable after an AWK keyword, built-in function or special variable (`FS`, `NR`, `length`, `index`, `log`...). In AWK, `log` stays the function, so the value cannot be read, and a constant named `FS` or `NR` replaces the special variable in every expression and script that reads it. Rename the constant or the connector variable.
- **No constant that holds a reference, read by its name.** A constant such as `QUERY: ${file::query.sql}` is not a variable: read by its name, it is empty. A constant that holds another reference gives the reference as written, unresolved. Write `${constant::QUERY}` in a text, or pass it to a script through a `variables` entry of another name (`query: ${constant::QUERY}`).
- **A text is not an array, a table is not a text.** A constant, a connector variable or a text source is a text: a program that uses its name as an array (`BLOCK_SIZE[1] = 2`) fails when it starts. A table source is an array: a program that reads it or assigns it as a text (`print disks`, `disks = $1`) fails when it gets there. The expression has no value, the script fails.
- **No program variable named like a source of the job.** A variable of the program that has the name of a source that ran before it starts with that source: a scalar assigned over a table source fails, as above, and an array of the program that is named like a table source starts with its rows, which the program then reads back as its own (`for (k in pools)`). Rename the variable.
- **No function named like a connector value.** A script function named like a constant, a connector variable or a source hides that value: the script cannot read it, and a reader takes one for the other. In the `prepare` script of a mapping, such a function fails the script when a value of the mapping reads that name. Rename the function.
- **No `variables` entry named like a connector value.** The entry wins over the connector value of that name, silently. Remove the entry, since the script already has the name, or rename it. Two exceptions: a constant that holds a reference passes its resolved value under another name, as above; and an entry that names the table source it references (`raw: ${source::raw}`) gives the same table or object, and makes that source run first (see [Scripts and Sources](#scripts-and-sources)): keep it. An entry that references a text source gives the table the text converts to, not the text: rename it.

### State Ids

`rate(value, id)`, `fakeCounter(rate, id)` and `accumulate(delta, id)` keep a state on the monitor under their id, the key of the metric when the id is omitted.

- **An id in quotes.** Write the id as a text in quotes, made of letters, digits, `_`, `.` and `-`: `rate($3, "in")`. An id read from a cell or a variable changes with the data: the state is lost when it changes, and it can meet the id of another metric.
- **One id per call.** In a monitor (its discovery and its collect), each call of a function takes its own id. Two calls of the same function with the same id in one value: the whole value has none. In two values: both share one state and give wrong results, with no error. Each function keeps its own states, so `rate` and `fakeCounter` may use the same id.

  ```yaml
  # Wrong: the two counters share the state "io"
  hw.network.io{direction="receive"}: = fakeCounter($3, "io")
  hw.network.io{direction="transmit"}: = fakeCounter($4, "io")
  # Right: one id each, or no id
  hw.network.io{direction="receive"}: = fakeCounter($3, "in")
  hw.network.io{direction="transmit"}: = fakeCounter($4, "out")
  ```

### Persistent Scripts

- **No state set in `BEGIN`.** A `persistent` script runs `BEGIN` on every run: `BEGIN { total = 0 }` starts the total again each time. Rely on a variable never assigned (0 or the empty text), or set an initial value once behind a test (`if (!started) { ...; started = 1 }`). See [Persistent Variables](computes/awk.html#persistent-variables).
- **A state of its own name.** A variable named like a constant, a connector variable, a source or a `variables` entry is given again on every run, and keeps nothing.
- **A state that does not grow.** An array keyed by a name, a file or an id keeps every key it was ever given: delete the keys that are gone.
- **No `NR` as a total.** `NR` starts from 0 on every run: count with a variable of the script.

### Scripts and Sources

- **A source that ran before the script.** A script sees only the sources of its job (or of its `beforeAll`, `afterAll` or tool) that ran before it in this run. A source that runs after the script, or the source of the script itself, is an empty variable there. Reading a source by its name does not make it run first: a `${source::}` reference orders the sources, a name does not (the expressions of a [`forEach`](objects.html#run-a-source-for-each-entry-foreach) and of a [`toMap`](computes/to-map.html) are the exception: the sources of the job that they read by name run first). Declare the source before the source of the script: sources with no reference between them run in the order they are declared, and a source that references another runs after it. When the source read by name references sources that the source of the script does not, reference it in a `variables` entry of the script instead (`raw: ${source::raw}` for a table source or an object), which makes it run first. Use `executionOrder` only as a last resort, see [Source Ordering Within a Job](sources/index.html#source-ordering-within-a-job).

  ```yaml
  sources:
    # Wrong: model runs after inventory, so the script reads an empty model
    inventory:
      type: commandLine
      commandLine: /opt/acme/bin/acmecli inventory
      computes:
      - type: awk
        output: table
        script: |
          { print $1, model }
    model:
      type: commandLine
      commandLine: /opt/acme/bin/acmecli model
  ```

  ```yaml
  sources:
    # Right: model is declared first, so it runs first
    model:
      type: commandLine
      commandLine: /opt/acme/bin/acmecli model
    inventory:
      type: commandLine
      commandLine: /opt/acme/bin/acmecli inventory
      computes:
      - type: awk
        output: table
        script: |
          { print $1, model }
  ```

## References in Compute Attributes

### Format

A compute attribute can reference:

#### A resource attribute

```yaml
${resource.attribute::<attribute-key>}
```

#### A protocol property

```yaml
${protocol::<protocol-type>.<property>}
```

#### A source content

```yaml
${source::<source-name>}
```

### Examples

#### Replace a value with a protocol property

The following example turns the JSON body into a table, then replaces the value `PORT` in column `2` with the HTTP port configured for the protocol:

```yaml
sources:
  deviceUrl:
    type: http
    path: /api/device
    computes:
      - type: json2Table
        entryKey: /
        properties: [ /url ]
      - type: replace
        column: 2
        existingValue: "PORT"
        newValue: ${protocol::http.port}
```

#### Append content from another source

The following example appends the content of another source of the same job to the value in column `2`. The referenced source must produce a text: a table there is rejected (`TABLE_INTERPOLATED`, see [Strict Content Types](design-principles.html#strict-content-types)).

```yaml
sources:
  deviceName:
    type: http
    path: /api/device
    computes:
      - type: json2Table
        entryKey: /
        properties: [ /name ]
      - type: append
        column: 2
        value: " - ${source::firmwareVersion}"
```

#### Reference a resource attribute

The following example keeps only the hosts whose URL, in column `3`, matches the URL built from the `host.name` resource attribute:

```yaml
sources:
  hosts:
    type: http
    path: /api/hosts
    computes:
      - type: json2Table
        entryKey: /hosts
        properties: [ /id, /url ]
      - type: keepOnlyMatchingLines
        column: 3
        valueList: [ "https://${resource.attribute::host.name}" ]
```

## Runtime Credential Macros (`%{...}`)

`%{...}` macros inject the resource's configured credentials at **execution time**. They work in HTTP sources and criteria (`url`, `path`, `header`, `body`, `authenticationToken`) and in command lines (SSH/local/WMI):

| Macro | Resolves to |
| --- | --- |
| `%{USERNAME}` | The configured username. |
| `%{PASSWORD}` | The configured password. |
| `%{HOSTNAME}` | The hostname of the resource being monitored. |
| `%{AUTHENTICATIONTOKEN}` | The configured authentication token. |
| `%{PASSWORD_BASE64}` | Base64-encoded password. |
| `%{BASIC_AUTH_BASE64}` | Base64 of `username:password` — ready for `Authorization: Basic %{BASIC_AUTH_BASE64}`. |
| `%{SHA256_AUTH}` | SHA-256 hex digest of the authentication token. |

```yaml
header: "Authorization: Basic %{BASIC_AUTH_BASE64}"
```

To escape the injected value for the surrounding syntax, wrap the macro as `%{esc(TYPE)::MACRO}` where `TYPE` is one of `json`, `xml`, `url`, `regex`, `windows`, `cmd`, `powershell`, `linux`, `bash`, `sql`, `wql`:

```yaml
body: '{ "user": "%{esc(json)::USERNAME}", "password": "%{esc(json)::PASSWORD}" }'
commandLine: mytool --password '%{esc(bash)::PASSWORD}'
```

The same types escape the `${esc(TYPE)::...}` references to attributes and parameters, wherever these references are replaced, and `esc("url", value)` does the same in an AWK expression or script. The credential macros, expanded in HTTP fields and command lines only, are not expanded in a SQL or WQL query nor in the regular expressions of a source: the `sql`, `wql` and `regex` types serve the references there.

Most types escape the **inside** of a string of their syntax, the quotes being written in the connector:

| Type | Write the macro | Escaping |
| --- | --- | --- |
| `bash` (or `linux`) | Between single quotes of a POSIX shell command: `--password '%{esc(bash)::PASSWORD}'` | `'` becomes `'\''`: nothing is expanded between single quotes |
| `powershell` | Between single quotes, in a PowerShell command between double quotes: `-Command "... -Password '%{esc(powershell)::PASSWORD}'"` | `'` and the typographic quotes (‘ ’ ‚ ‛) doubled. A PowerShell command reaches PowerShell through `cmd.exe`, whose double quotes keep `& \| < > ^ ( )` literal, but not `"` and `%`: a value holding them is not protected |
| `cmd` (or `windows`) | Not as a general escape | `^` before `^ & \| < > ( ) % "`, which keeps a value from chaining commands outside of double quotes, but leaves its spaces splitting it into several arguments, and inside double quotes `cmd.exe` keeps the `^` and still expands `%VAR%`. Use a credential without spaces or quotes |
| `sql` | Between single quotes of a SQL query (references only) | `\` and `'` doubled. Doubling backslashes suits a server reading `\` as an escape (MySQL and MariaDB by default); elsewhere (PostgreSQL with its default `standard_conforming_strings`, SQL Server, Oracle, MySQL or MariaDB in `NO_BACKSLASH_ESCAPES` mode) a value holding a `\` no longer matches: give such a parameter a `pattern` refusing `\` as well |
| `wql` | Between single or double quotes of a WQL comparison (references only), not in a `LIKE` pattern, where WQL does not read `\` as an escape | `\`, `'` and `"` preceded with `\` |
| `json` | Between double quotes of a JSON string | `\`, `"` and the control characters escaped |
| `xml` | In XML character data or a quoted attribute value | `&`, `<`, `>`, `"`, `'` as entities |
| `url` | In the path or the query of a URL, or in a form body; not in the scheme or the host of an absolute URL, where a value would send the request, credentials included, elsewhere (`localhost` needs no encoding); not in a header: a header value is not URL-decoded, so a token would change (`+`, `/`, `=`) | Percent-encoded, `/` included, and a value of dots only. A server decoding `%2F` before routing may still climb with `..%2F` |
| `regex` | In a [regular expression](#regular-expressions) of the connector (`keep`, `exclude`, `keepOnlyMatchingLines`...), **outside** of a `[...]` character class, where `-` would still form a range (references only) | `\` before `\ ^ $ . \| ? * + ( ) [ ] { }` |

The [tools](tools.html#validation-and-review) section lists which escape each field of a tool takes, and what the review of a tool checks.

> [!WARNING]
> Macro names must be written in full and in uppercase. A misspelled or unknown macro (e.g. `%{BASICAUTH}`) is silently replaced with an **empty string**. Token-based macros (`%{AUTHENTICATIONTOKEN}`, `%{SHA256_AUTH}`) resolve to empty in command lines.

The related `${sudo::command}` macro is the command, elevated when the user enables sudo for it (`useSudo` and `useSudoCommands`) — see [Reuse and Configuration](reuse-and-configuration.html#elevated-commands).

## Regular Expressions

Every regular expression of a connector is a Java regular expression ([`java.util.regex.Pattern`](https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/util/regex/Pattern.html)), compiled as written: `(a|b)` groups and alternates, `\s` is a whitespace, `\d` a digit, `\b` a word boundary, `{2}` a quantifier, and lookaheads and inline flags (`(?i)`, `(?-i)`, `(?s)`) work. Escape a literal `(`, `)`, `|`, `{` or `}`: `\(`, `\|`.

MetricsHub searches the text for the expression: a match anywhere is enough (unanchored, like `grep`). Use `^` and `$` to anchor it.

| Field | Flags |
| --- | --- |
| `expectedResult` of the [`http`](detection/http.html), [`sql`](detection/sql.html) and [`jmx`](detection/jmx.html) criteria | Case-insensitive. `^` and `$` match at the start and the end of the whole text |
| `expectedResult` of the [`commandLine`](detection/command-line.html), [`snmpGet`](detection/snmp-get.html), [`snmpGetNext`](detection/snmp-getnext.html), [`wbem`](detection/wbem.html) and [`wmi`](detection/wmi.html) criteria | Case-insensitive and multiline: `^` and `$` match at the start and the end of each line |
| `regExp` of the [`keepOnlyMatchingLines`](computes/keep-only-matching-lines.html) and [`excludeMatchingLines`](computes/exclude-matching-lines.html) computes | Case-insensitive |
| `keep` and `exclude` of the [`commandLine`](sources/command-line.html) source and of the [`toTable`](computes/to-table.html) compute | Case-insensitive |

Start an expression with `(?-i)` to make it case-sensitive.

The references (`${var::...}`, `${param::...}`, `${constant::...}`, `${attribute::...}`) are replaced before the expression is compiled: a connector variable that lands in a regular expression, such as `matchName` or `serviceNames` set in `metricshub.yaml`, is a Java regular expression too (`serviceNames: cron|snmp`). To match the value of a reference literally, write it as `${esc(regex)::...}` (the `regex` type above).

> [!NOTE]
> MetricsHub no longer reads the PSL (PATROL Script Language) syntax of the regular expressions of older connectors. To port one:
>
> - `\(a\)\|\(b\)` becomes `(a)|(b)`: in PSL, `\(`, `\)`, `\|`, `\{` and `\}` were the operators, and a bare `(`, `)`, `|`, `{` or `}` a literal character.
> - `HBA(s)` becomes `HBA\(s\)`.
> - `\<word\>` becomes `\bword\b`.
> - `\s` is now a whitespace, where PSL dropped the backslash and matched the letter `s`. Inside `[...]`, a backslash now escapes the next character, where PSL matched a literal backslash.

## A `;` in a Cell

A `;` that a compute writes into a cell is an ordinary character of that cell: appending `;value` to a column adds no column, and only a conversion (`toTable`, `json2Table`, `json2List`, `xml2Csv`, an `awk` with `output: table`) turns a text into a table. Where a table becomes a text, see [Serialization Details](sources/index.html#serialization-details-you-must-know).

Use [insertColumn](computes/insert-column.html) to add a column.

> [!TIP]
> Keep mapping expressions short.
> Move heavier logic into AWK compute scripts for maintainability.

## Common Mistakes

- broken source paths when refactoring monitor names
- using relative source references where absolute references are required
- mixing positional columns after compute pipeline changes without remapping
- embedding secrets directly instead of protocol/resource references
