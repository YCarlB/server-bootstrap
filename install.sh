#!/usr/bin/env bash
# shellcheck disable=SC2329
set -Eeuo pipefail
umask 077

readonly INSTALLER_API_URL='https://api.github.com/repos/Theta-cloud/node-traffic-hub/contents/scripts/node-installer.sh?ref=master'

temporary_installer=''

# 删除本次下载的私有安装器，不修改安装器已经创建的节点文件。
cleanup() {
  if [[ -n "$temporary_installer" && -f "$temporary_installer" ]]; then
    rm -f -- "$temporary_installer"
  fi
}

trap cleanup EXIT HUP INT TERM

command -v curl >/dev/null 2>&1 || {
  printf '%s\n' '错误: 当前系统缺少 curl' >&2
  exit 1
}

github_token=''
read -r -s -p 'GitHub Token: ' github_token
printf '\n'
[[ -n "$github_token" ]] || {
  printf '%s\n' '错误: GitHub Token 不能为空' >&2
  exit 1
}

temporary_installer=$(mktemp "${TMPDIR:-/tmp}/node-installer.XXXXXX")
download_status=0
{
  printf 'header = "Authorization: Bearer %s"\n' "$github_token"
  printf '%s\n' 'header = "Accept: application/vnd.github.raw+json"'
  printf '%s\n' 'header = "X-GitHub-Api-Version: 2022-11-28"'
} | curl --disable --config - --fail --silent --show-error --location \
  --connect-timeout 10 --max-time 120 --retry 2 \
  --output "$temporary_installer" "$INSTALLER_API_URL" || download_status=$?

if (( download_status != 0 )); then
  github_token=''
  unset github_token
  exit "$download_status"
fi

chmod 700 "$temporary_installer"
exec 9< <(printf '%s\n' "$github_token")
github_token=''
unset github_token

installer_status=0
NODE_INSTALLER_TOKEN_FD=9 bash "$temporary_installer" || installer_status=$?
exec 9<&-
exit "$installer_status"
