#!/usr/bin/env bash

# Status line script for Claude Code
# Displays: Branch, Model, Cost, Duration, Lines changed, and an optional quote

# Parse flags
NO_QUOTES=0
for arg in "$@"; do
  case "$arg" in
    --no-quotes)
      NO_QUOTES=1
      ;;
  esac
done

# Also allow env toggle for flexibility
if [ "${CLAUDE_STATUSLINE_NO_QUOTES:-}" = "1" ]; then
  NO_QUOTES=1
fi

# Check if jq is installed
if ! command -v jq >/dev/null 2>&1; then
  echo "Error: jq is required but not installed. Please install jq first." >&2
  exit 1
fi

# Read JSON input from stdin
input=$(cat)

# Validate JSON input
if [ -z "$input" ]; then
  echo "Error: No JSON input received from Claude Code." >&2
  exit 1
fi

# Extract data from JSON
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // 0' 2>/dev/null)
duration_ms=$(echo "$input" | jq -r '.cost.total_duration_ms // 0' 2>/dev/null)
lines_added=$(echo "$input" | jq -r '.cost.total_lines_added // 0' 2>/dev/null)
lines_removed=$(echo "$input" | jq -r '.cost.total_lines_removed // 0' 2>/dev/null)
model_name=$(echo "$input" | jq -r '.model.display_name // "Sonnet 4.5"' 2>/dev/null)
model_id=$(echo "$input" | jq -r '.model.id // ""' 2>/dev/null)
workspace_dir=$(echo "$input" | jq -r '.workspace.current_dir // .workspace.project_dir // ""' 2>/dev/null)

# Validate critical values were parsed successfully
if [ -z "$cost" ] || [ "$cost" = "null" ]; then
  echo "Error: Failed to parse session data. Invalid or malformed JSON input." >&2
  exit 1
fi

# Get current git branch (use workspace directory if available)
if [ -n "$workspace_dir" ] && [ -d "$workspace_dir" ]; then
  branch=$(git -C "$workspace_dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "no-branch")
else
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "no-branch")
fi

# Format duration (convert milliseconds to seconds)
if [ "$duration_ms" != "0" ] && [ "$duration_ms" != "null" ]; then
  duration_seconds=$((duration_ms / 1000))
  minutes=$((duration_seconds / 60))
  seconds=$((duration_seconds % 60))
  if [ $minutes -gt 0 ]; then
    duration_str="${minutes}m${seconds}s"
  else
    duration_str="${seconds}s"
  fi
else
  duration_str="0s"
fi

if [ "$NO_QUOTES" -ne 1 ]; then
  # Fetch quote with 5-minute caching
  get_quote() {
    local cache_file="/tmp/claude_statusline_quote.txt"
    local cache_max_age=300  # 5 minutes in seconds
    local fallback_quote="\"Code is poetry\" - Anonymous"

    # Check if cache exists and is fresh (less than 5 minutes old)
    if [ -f "$cache_file" ]; then
      # Portable mtime check: GNU `stat -c %Y` first, then BSD `stat -f %m`.
      # Avoid inline arithmetic with command substitution to prevent multi-line issues.
      local now mtime cache_age
      now=$(date +%s)
      if mtime=$(stat -c %Y "$cache_file" 2>/dev/null); then
        :
      else
        mtime=$(stat -f %m "$cache_file" 2>/dev/null || echo 0)
      fi
      # Ensure numeric value (defensive in case of unexpected output)
      mtime=${mtime//[^0-9]/}
      [ -z "$mtime" ] && mtime=0
      cache_age=$(( now - mtime ))

      # Use cached quote if it's less than 5 minutes old
      if [ "$cache_age" -lt "$cache_max_age" ]; then
        cat "$cache_file"
        return 0
      fi
    fi

    # Cache is stale or doesn't exist - try to fetch new quote from API
    local api_response=$(curl -s --max-time 2 "https://zenquotes.io/api/random" 2>/dev/null)
    local curl_exit_code=$?

    if [ $curl_exit_code -eq 0 ] && [ -n "$api_response" ]; then
      # Parse the JSON response (ZenQuotes returns an array, so use .[0])
      local quote_text=$(echo "$api_response" | jq -r '.[0].q // empty' 2>/dev/null)
      local quote_author=$(echo "$api_response" | jq -r '.[0].a // "Unknown"' 2>/dev/null)

      if [ -n "$quote_text" ] && [ "$quote_text" != "null" ] && [ "$quote_text" != "empty" ]; then
        # Format quote and save to cache
        local formatted_quote="\"$quote_text\" - $quote_author"
        echo "$formatted_quote" > "$cache_file"
        echo "$formatted_quote"
        return 0
      fi
    fi

    # API failed - try to use old cached quote as fallback
    if [ -f "$cache_file" ]; then
      cat "$cache_file"
      return 0
    fi

    # No cache available, use fallback
    echo "$fallback_quote"
  }

  quote=$(get_quote)
fi

# Prepare model display string (include ID only if available)
if [ -n "$model_id" ] && [ "$model_id" != "null" ]; then
  model_display="$model_name \033[2;90m($model_id)\033[0m"
else
  model_display="$model_name"
fi

# Apply dim gray color to each word in the quote to ensure color persists on line wrap
# This workaround applies the color code to each word individually
apply_color_per_word() {
  local text="$1"
  local color_code="\033[2;90m"
  local reset_code="\033[0m"

  # Split the text into words and apply color to each word
  local words=($text)
  local result=""
  local word

  for word in "${words[@]}"; do
    result+="${color_code}${word}${reset_code} "
  done

  # Remove trailing space and output
  echo -n "${result% }"
}

if [ "$NO_QUOTES" -ne 1 ]; then
  colored_quote=$(apply_color_per_word "$quote")
  # Build and print status line with emojis, colors, and quote
  printf "🌿 \033[1;92m%s\033[0m | 🤖 \033[1;96m%b\033[0m | 💰 \033[1;93m\$%.4f\033[0m | ⏱️ \033[1;97m%s\033[0m | 📝 \033[1;92m+%s\033[0m/\033[1;91m-%s\033[0m | 💬 %b" \
    "$branch" \
    "$model_display" \
    "$cost" \
    "$duration_str" \
    "$lines_added" \
    "$lines_removed" \
    "$colored_quote"
else
  # Print without quote segment
  printf "🌿 \033[1;92m%s\033[0m | 🤖 \033[1;96m%b\033[0m | 💰 \033[1;93m\$%.4f\033[0m | ⏱️ \033[1;97m%s\033[0m | 📝 \033[1;92m+%s\033[0m/\033[1;91m-%s\033[0m" \
    "$branch" \
    "$model_display" \
    "$cost" \
    "$duration_str" \
    "$lines_added" \
    "$lines_removed"
fi
