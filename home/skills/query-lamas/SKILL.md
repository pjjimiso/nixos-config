---
name: query-lamas
description: Query events (log documents) in a LAMAS Elasticsearch cluster for a time frame and a namespace or index pattern, via ES|QL. Use when asked to find, list, count or search LAMAS logs or events.
---

# LAMAS events

Every run needs three inputs: **cluster**, **time frame**, **target**. The query script is read-only and reaches the cluster from any directory through the shared keys in `~/Projects/agents/elastic`.

## 1. Gather the inputs

Take what the request already states; ask for **every** missing or ambiguous input in one question (the question tool when you have it, else in chat). Run nothing until all three are settled. As a subagent with no way to ask, return to the caller naming the missing inputs.

- **cluster**: a `lamas-*` name. Map site names via `clusters.json` (`ORSTG` → `lamas-or-stg`, `F25` → `lamas-or-prod`); offer the list as options:
  `jq -r '.clusters | to_entries[] | select(.value.type=="lamas") | "\(.key)\t\(.value.site)"' ~/Projects/agents/elastic/clusters.json`
- **time frame**: the last `30s` / `15m` / `2h` / `1d` / `1w`, or a range `START..END` (anything GNU `date -d` parses, e.g. `2026-12-07 08:00..2026-12-07 09:00`; empty END = now).
- **target**: a namespace (`imcloud` → `logs-*-imcloud`) or an index pattern (`logs-kafka.log-*`, `metrics-*-lamas`). Once the cluster is known, offer its namespaces as options:
  `~/Projects/agents/elastic/es.sh <cluster> GET '/_data_stream/logs-*?filter_path=data_streams.name' | jq -r '.data_streams[].name' | sed 's/.*-//' | sort | uniq -c | sort -rn`

## 2. Query

```bash
~/.agents/skills/query-lamas/scripts/events.sh [-f txt|csv|json] <cluster> <target> <time-frame> ['<esql-tail>']
```

With no tail it lists the latest 20 events. The tail is ES|QL piped after the time filter; a tail without `LIMIT` gets `| LIMIT 100`, and one without `STATS`/`KEEP`/`DROP` is cut to `@timestamp`, dataset, host, level and the first 200 chars of `message` (add your own `KEEP` for other fields). The first output line is the exact query run.

Volume is huge (or-stg `imcloud` ≈ 55M events / 15 min): to answer "how many / which / when", aggregate rather than list rows.

```text
counts per dataset  | STATS events = COUNT(*) BY data_stream.dataset | SORT events DESC
timeline            | STATS events = COUNT(*) BY t = BUCKET(@timestamp, 5 minutes) | SORT t
errors              | WHERE TO_LOWER(log.level) == "error" | SORT @timestamp DESC | LIMIT 20
text search         | WHERE QSTR("message:*timeout*") | SORT @timestamp DESC | LIMIT 20
one host            | WHERE host.name == "RF3SCN1001X028" | SORT @timestamp DESC | LIMIT 20
```

Search text with `QSTR` (inverted index, case-insensitive): `LIKE` and `TO_LOWER(message) LIKE` scan every row and time out (HTTP 504) on busy patterns within 1h. `MATCH(message, "x")` hits whole tokens only, so it misses `x` inside `ifa-x.host.com`.

Name columns `earliest` / `latest`: `first` and `last` are reserved in ES|QL (`parsing_exception: mismatched input 'first'`).

`Unknown column` means the pattern doesn't map that field; list fields with `~/Projects/agents/elastic/es.sh <cluster> GET '/<pattern>/_field_caps?fields=*&filter_path=fields.*.*.type'`. HTTP 401: run `~/Projects/agents/elastic/check-keys.sh` and tell the owner which key failed (they rotate it with `create-key.sh <cluster>`).

## 3. Report

State cluster, target pattern, time frame and the query, then the answer reduced to what was asked (counts, top-N, the few relevant events), not the raw table.
