#!/bin/bash

# Ensure required tools are installed
if ! command -v aws &>/dev/null || ! command -v fzf &>/dev/null || ! command -v jq &>/dev/null; then
  echo "Error: Ensure AWS CLI, jq, and fzf are installed."
  exit 1
fi

# Detect mode: --ip <address>
if [[ "$1" == "--ip" && -n "$2" ]]; then
  SEARCH_IP="$2"
  echo "Searching all hosted zones for records pointing to: $SEARCH_IP" >&2

  HOSTED_ZONES=$(aws route53 list-hosted-zones --query "HostedZones[*].{ID:Id}" --output text)

  MATCHES=()

  for ZONE_ID in $HOSTED_ZONES; do
    echo -ne "Searching zone: $ZONE_ID\r" >&2
    RECORDS=$(aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" --output json)

    MATCHED=$(echo "$RECORDS" | jq -r --arg IP "$SEARCH_IP" '
            .ResourceRecordSets[] |
            select(.ResourceRecords != null and any(.ResourceRecords[]; .Value == $IP)) |
            .Name
        ')

    if [[ -n "$MATCHED" ]]; then
      while IFS= read -r name; do
        MATCHES+=("$name")
      done <<<"$MATCHED"
    fi
  done

  echo -ne "                                          \r" >&2 # Clear progress line

  if [[ ${#MATCHES[@]} -eq 0 ]]; then
    echo "No records found pointing to $SEARCH_IP" >&2
    exit 1
  fi

  # Output all matching records
  for name in "${MATCHES[@]}"; do
    echo "${name%?}" # Trim trailing dot
  done
  exit 0
fi

# Hide cursor
tput civis >&2

# Step 1: Get Hosted Zone List and Select One
echo -ne "Fetching Route 53 Hosted Zones...\r" >&2
HOSTED_ZONES=$(aws route53 list-hosted-zones --query "HostedZones[*].{ID:Id, Name:Name}" --output json | jq -r '.[] | "\(.Name)\t\(.ID)"')
echo -ne "                                          \r" >&2 # Clears loading message

ZONE_NAME=$(echo "$HOSTED_ZONES" | cut -f1 | fzf --prompt="Select Hosted Zone: " --height=20 --border --reverse)

# If no selection, exit
if [ -z "$ZONE_NAME" ]; then
  tput cnorm >&2
  exit 1
fi

# Extract Hosted Zone ID
HOSTED_ZONE_ID=$(echo "$HOSTED_ZONES" | grep "^$ZONE_NAME" | cut -f2)

# Step 2: Fetch Records for Selected Hosted Zone
echo -ne "Fetching DNS Records for $ZONE_NAME...\r" >&2
RAW_RECORDS=$(aws route53 list-resource-record-sets --hosted-zone-id "$HOSTED_ZONE_ID" --output json)
echo -ne "                                          \r" >&2

# Process records with jq
FORMATTED_RECORDS=$(echo "$RAW_RECORDS" | jq -r '
    .ResourceRecordSets[] |
    (
        .Name | rtrimstr(".")
    ) as $name |
    (
        .Type
    ) as $type |
    (
        if .TrafficPolicyInstanceId then 
            "Traffic Policy: " + .TrafficPolicyInstanceId
        elif .AliasTarget then 
            .AliasTarget.DNSName
        elif .ResourceRecords then 
            (
                if .ResourceRecords[0].Value == "Traffic policy record" then 
                    "Traffic Policy: " + (.TrafficPolicyInstanceId // "Unknown")
                else 
                    (.ResourceRecords | map(.Value) | join(", "))
                end
            )
        else 
            "N/A"
        end
    ) as $values |
    "\($name)\t\($type)\t\($values)"
')

# Ensure formatting with `column -t`
FORMATTED_RECORDS=$(echo -e "NAME\tTYPE\tVALUES\n$FORMATTED_RECORDS" | column -t -s $'\t')

# Show formatted output in fzf
SELECTED_RECORD=$(echo "$FORMATTED_RECORDS" | fzf --header-lines=1 --prompt="Search & Select Record: " --height=30 --border --reverse)

# If no record is selected, exit
if [ -z "$SELECTED_RECORD" ]; then
  tput cnorm >&2
  exit 1
fi

# Extract the record name only (first column)
RECORD_NAME=$(echo "$SELECTED_RECORD" | awk '{print $1}')

# Output the selected record name
echo "Selected: $RECORD_NAME" >&2
echo -n "$RECORD_NAME"

# Restore cursor visibility
tput cnorm >&2
