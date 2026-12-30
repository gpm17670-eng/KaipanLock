#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "用法：bash scripts/configure-identifiers.sh com.yourname [10位TeamID]" >&2
  exit 1
fi

prefix="$1"
team_id="${2:-ABCDE12345}"
if [[ ! "$prefix" =~ ^[A-Za-z0-9.-]+$ ]]; then
  echo "前缀只能包含字母、数字、点和连字符，例如 com.yourname" >&2
  exit 1
fi
if [[ ! "$team_id" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "Team ID 必须是 10 位大写字母或数字，例如 ABCDE12345" >&2
  exit 1
fi

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
app_id="${prefix}.KaipanLock"
group_id="group.${app_id}"

perl -pi -e "s/com\\.example\\.KaipanLock/${app_id}/g" "$repo_root/project.yml"
perl -pi -e "s/group\\.com\\.example\\.KaipanLock/${group_id}/g" \
  "$repo_root/KaipanLock/KaipanLock.entitlements" \
  "$repo_root/KaipanLockMonitor/KaipanLockMonitor.entitlements" \
  "$repo_root/KaipanLock/Shared/GuardDefinition.swift"

perl -pi -e "s/ABCDE12345\\.com\\.example\\.KaipanLock/${team_id}.${app_id}/g; s/ABCDE12345/${team_id}/g" \
  "$repo_root/KaipanLock/KaipanLock.entitlements"
perl -pi -e "s/ABCDE12345\\.com\\.example\\.KaipanLock\\.Monitor/${team_id}.${app_id}.Monitor/g; s/ABCDE12345/${team_id}/g" \
  "$repo_root/KaipanLockMonitor/KaipanLockMonitor.entitlements"

echo "Bundle ID：${app_id}"
echo "Monitor Bundle ID：${app_id}.Monitor"
echo "App Group：${group_id}"
echo "TrollStore Team ID：${team_id}"
