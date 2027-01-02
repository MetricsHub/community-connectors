keywords: toText, compute, table to text, serialize, awk, content type
description: The toText compute turns a table into text, one line per row, so that a text compute such as awk can read it.

# toText (Compute)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

A source result is a **text** (lines), a **table** (rows of cells) or an [object](../objects.html). On an object, `toText` writes one line of JSON. Use `toText` to turn a table into text before a compute that reads text, in practice before an [`awk` compute](./awk.html) whose script parses the rows of a table produced by `snmpTable`, `wmi`, `wbem`, `sql`, `json2Table`, ... as `;`-separated lines. Write it also at the end of a table source that a [textUnion](../sources/text-union.html) reads.

Each row becomes one line, the cells are joined with `;` and the line ends with a `;`. A `;` inside a cell is replaced by `,` so that the number of columns does not change, and a line break inside a cell by a space, so that the row stays on one line. The result is text only: the table is gone until a `toTable` rebuilds one. An `awk` compute writes text as well, so when its output is meant as a table, follow it with a `toTable` (MetricsHub inserts none, and a text read as a table is rejected, see the [content types](./index.html#content-types)), or declare `output: table` on the `awk`. A `toText` on a text is rejected (`TEXT_FEEDS_TABLE`, whose hint reads "write a toTable, or output: table on an awk or snmpGet source"): remove the `toText`.

MetricsHub inserts nothing before an `awk` compute: without `toText`, an `awk` that follows a table reads it structured, one record per row and one field per cell (`$1..$NF`). Write `toText` only for a script that parses the `;`-separated lines.

## Syntax

```yaml
sources:
  fans:
    type: snmpTable
    oid: 1.3.6.1.4.1.674.10892.5.4.700.12.1
    selectColumns: [ ID, 2, 5, 6 ]
    computes:
    - type: toText
    - type: awk
      output: table
      script: |
        BEGIN { FS = ";" }
        { print $1, $2, $3 / 60 }
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `toText`. |

## Table Transformation Example

> [!TABS]
>
> - <span class="fa-solid fa-table-list"></span> Input
>
>   | ID | Name | Speed |
>   | --- | --- | --- |
>   | 1 | Fan 1 | 3000 |
>   | 2 | Fan 2; rear | 2700 |
>
> - <span class="fa-solid fa-file-lines"></span> Result (text)
>
>   ```text
>   1;Fan 1;3000;
>   2;Fan 2, rear;2700;
>   ```

A cell holding `Fan 3`, a line break and `spare` is written `Fan 3 spare`.

## Recommended Pattern

- Set `FS = ";"` in the AWK script that follows, and declare `output: table` on it when its result is read as a table, printing one argument per cell.
- Write no `toText` before an `awk` that can read the cells as fields (`$1..$NF`): the cells keep their `;` and their line breaks.
- Keep the table typed rather than converting it: one table compute (`translate`, `multiply`, `keepOnlyMatchingLines`, ...) when one is enough, one `awk` compute with `output: table` for two or more consecutive computes that AWK expresses (see [Awk Or Computes](./index.html#awk-or-computes)).

## Common Mistakes

- Reading the cells with the default AWK field separator (whitespace): set `FS = ";"`.
- Expecting a `;` or a line break inside a cell to survive: they become `,` and a space.
- Following `toText` with a table compute, or ending a chain that the `mapping` reads with `toText`: the connector does not load (`TEXT_FEEDS_TABLE`). A `toTable` written in between converts the text back, but a `;` inside a cell comes back as a `,` and a line break as a space.
