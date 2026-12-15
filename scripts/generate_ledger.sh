#!/usr/bin/env bash

target_dir="${1:-batches}"

maintainer_id="241008660"
high_value_limit=500

if [[ ! -d "$target_dir" ]]; then
    echo "ERROR: Target directory does not exist" >&2
    exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)

if [[ ${#csv_files[@]} -eq 0 ]]; then
    echo "ERROR: No CSV files found" >&2
    exit 1
fi

total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

for filepath in "${csv_files[@]}"; do
    while IFS=, read -r tx_id category status amount; do

        ((total_tx++))
        ((cat_tx["$category"]++))

        if [[ "$status" == "APPROVED" ]]; then
            ((approved_volume += amount))
            ((cat_approved["$category"] += amount))
        fi

        if [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
            ((total_issues++))
            ((cat_issues["$category"]++))
        fi

        if (( amount > high_value_limit )); then
            ((high_value_tx++))
        fi

    done < "$filepath"
done

echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $maintainer_id"
echo "-Total Transactions: $total_tx"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $total_issues"
echo "-High-Value Transactions (>$high_value_limit): $high_value_tx"
echo ""
echo "## Breakdown by Category"

for category in $(printf '%s\n' "${!cat_tx[@]}" | sort); do

    if (( ${cat_issues["$category"]:-0} > 0 )); then
        result="REVIEW"
    else
        result="CLEAR"
    fi

    printf -- "-%s: %s transactions ($%s approved, %s issues) [%s]\n" \
        "$category" \
        "${cat_tx["$category"]}" \
        "${cat_approved["$category"]:-0}" \
        "${cat_issues["$category"]:-0}" \
        "$result"

done
# CARD_NUMBER=FAKE_TEST_VALUE
