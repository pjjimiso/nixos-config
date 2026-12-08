#!/usr/bin/env bash
# Read-only ES|QL query for events in a LAMAS cluster, via the shared es.sh
# (which holds the API keys). Works from any directory.
#
# Usage: events.sh [-f txt|csv|json] <cluster> <target> <time-frame> ['<esql-tail>']
#   cluster     a lamas-* name from clusters.json
#   target      namespace (imcloud -> logs-*-imcloud) or index pattern (logs-kafka.log-*)
#   time-frame  last N: 30s 15m 2h 1d 1w  |  range: START..END (GNU date -d; END empty = now)
#   esql-tail   ES|QL after the time filter, starting with '|'. Default: latest 20 events.
#               A tail without LIMIT gets '| LIMIT 100'; one without STATS/KEEP/DROP
#               is cut to @timestamp, dataset, host, level, message (200 chars).
#
# Prints '# <cluster>: <query>' then the result. Non-zero exit on error.
set -uo pipefail

DIR="${ELASTIC_AGENT_DIR:-$HOME/Projects/agents/elastic}"
ES="$DIR/es.sh" REGISTRY="$DIR/clusters.json"
usage() { sed -n '5,13p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

FORMAT=txt
[ "${1:-}" = -f ] && { FORMAT="${2:-}"; shift 2; }
[[ "$FORMAT" =~ ^(txt|csv|json)$ ]] || usage
[ $# -ge 3 ] || usage
CLUSTER="$1" TARGET="$2" FRAME="$3" TAIL="${4:-}"

type=$(jq -r --arg n "$CLUSTER" '.clusters[$n].type // empty' "$REGISTRY")
[ "$type" = lamas ] || {
  echo "'$CLUSTER' is not a LAMAS cluster. Known: $(jq -r '[.clusters | to_entries[] | select(.value.type=="lamas") | .key] | join(" ")' "$REGISTRY")" >&2
  exit 2; }

# A bare namespace (data stream namespaces are [a-z0-9_]) means its log data streams.
if [[ "$TARGET" =~ ^[a-z0-9_]+$ ]]; then INDEX="logs-*-$TARGET"; else INDEX="$TARGET"; fi

utc() { date -u -d "$1" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || { echo "bad time: '$1'" >&2; exit 2; }; }
if [[ "$FRAME" =~ ^([0-9]+)([smhdw])$ ]]; then
  declare -A unit=([s]=seconds [m]=minutes [h]=hours [d]=days [w]=weeks)
  WHERE="@timestamp > NOW() - ${BASH_REMATCH[1]} ${unit[${BASH_REMATCH[2]}]}"
elif [[ "$FRAME" == *..* ]]; then
  start=$(utc "${FRAME%%..*}") || exit 2
  WHERE="@timestamp >= TO_DATETIME(\"$start\")"
  end="${FRAME#*..}"
  [ -n "$end" ] && { end=$(utc "$end") || exit 2; WHERE+=" AND @timestamp < TO_DATETIME(\"$end\")"; }
else
  echo "bad time frame '$FRAME': use 15m/2h/1d/1w or START..END" >&2; exit 2
fi

[ -z "$TAIL" ] && TAIL="| SORT @timestamp DESC | LIMIT 20"
[[ "$TAIL" == \|* ]] || TAIL="| $TAIL"
grep -qiw limit <<<"$TAIL" || TAIL+=" | LIMIT 100"
# Row listings: project to the summary fields this pattern maps (KEEP fails on unknown ones).
if ! grep -qiwE 'stats|keep|drop' <<<"$TAIL"; then
  have=$("$ES" "$CLUSTER" GET "/$INDEX/_field_caps?fields=data_stream.dataset,host.name,log.level,message&ignore_unavailable=true&allow_no_indices=true&filter_path=fields.*.*.type" \
    | jq -r '.fields // {} | keys[]') || exit 1
  keep="@timestamp"
  for f in data_stream.dataset host.name log.level message; do grep -qx "$f" <<<"$have" && keep+=", $f"; done
  grep -qx message <<<"$have" && TAIL+=' | EVAL message = REPLACE(LEFT(message, 200), "[\\r\\n]+", " ")'
  TAIL+=" | KEEP $keep"
fi

QUERY="FROM $INDEX | WHERE $WHERE $TAIL"
echo "# $CLUSTER: $QUERY"
"$ES" "$CLUSTER" POST "/_query?format=$FORMAT" "$(jq -nc --arg q "$QUERY" '{query: $q}')"
