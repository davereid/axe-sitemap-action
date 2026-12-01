#!/usr/bin/env bash
# Runs axe on $URL, or on the URLs in the sitemap at $SITEMAP_URL. action.yml
# sets the environment variables from the action's inputs.
set -euo pipefail

if [[ -n "$SITEMAP_URL" ]]; then
  if [[ -z "$MINIMUM_PRIORITY" ]]; then
    query='//url/loc'
  # Checked before it goes into the XPath query.
  elif [[ "$MINIMUM_PRIORITY" =~ ^(0|1)?(\.[0-9]+)?$ ]] && awk -v p="$MINIMUM_PRIORITY" 'BEGIN { exit !(p <= 1) }'; then
    # The sitemap protocol's default priority is 0.5.
    query="//url[number(priority) >= $MINIMUM_PRIORITY or (not(priority) and 0.5 >= $MINIMUM_PRIORITY)]/loc"
  else
    echo '::error::minimum_priority must be a number from 0.0 to 1.0.'
    exit 1
  fi

  fetch() { curl -fsSL --compressed --retry 2 "$1"; }
  sitemap=$(fetch "$SITEMAP_URL")
  # A sitemap index lists other sitemaps: read the URLs from each of them.
  sitemaps=$(xq -x '/sitemapindex/sitemap/loc' <<< "$sitemap")
  docs=()
  if [[ -z "$sitemaps" ]]; then
    docs=("$sitemap")
  else
    while read -r child; do
      doc=$(fetch "$child")
      docs+=("$doc")
    done <<< "$sitemaps"
  fi

  locs=''
  unprioritized=0
  for doc in "${docs[@]}"; do
    found=$(xq -x "$query" <<< "$doc")
    locs+="$found"$'\n'
    if [[ -n "$MINIMUM_PRIORITY" ]]; then
      missing=$(xq -x '//url[not(priority)]/loc' <<< "$doc" | awk 'NF { n++ } END { print n + 0 }')
      unprioritized=$((unprioritized + missing))
    fi
  done
  if (( unprioritized > 0 )); then
    echo "::notice::$unprioritized sitemap URL(s) have no priority, so they were counted as 0.5, the sitemap protocol's default."
  fi
  # One URL per line, without the whitespace around it.
  mapfile -t urls < <(awk 'NF { print $1 }' <<< "$locs")
elif [[ -n "$URL" ]]; then
  urls=("$URL")
else
  echo '::error::Set url or sitemap_url.'
  exit 1
fi

if (( ${#urls[@]} == 0 )); then
  echo "::error::No URLs found in the sitemap${MINIMUM_PRIORITY:+ with a priority of $MINIMUM_PRIORITY or more}."
  exit 1
fi

if ! chromedriver=$(command -v chromedriver); then
  echo '::error::chromedriver not found. Run this action on a GitHub-hosted Ubuntu x64 runner, or install Chrome and chromedriver first.'
  exit 1
fi

args=(--exit --chromedriver-path "$chromedriver")
if [[ -n "$TAGS" ]]; then
  args+=(--tags "$TAGS")
fi
# Split on whitespace, with no quoting, so the arguments never run as shell code.
read -r -d '' -a extra <<< "$AXE_ARGUMENTS" || true

echo "Checking ${#urls[@]} URL(s) with axe."
"$AXE_BIN" "${args[@]}" "${extra[@]}" "${urls[@]}"
