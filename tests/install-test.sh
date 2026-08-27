#!/usr/bin/env bash
set -Eeuo pipefail

TEST_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
readonly TEST_DIR
SCRIPT_PATH=$(cd "$TEST_DIR/.." && pwd)/install.sh
readonly SCRIPT_PATH

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

# 验证引导脚本使用一次输入完成私有脚本下载和 Token 内存传递，并清理下载的临时文件。
test_bootstrap_downloads_and_runs_private_installer() {
  local root downloaded_path
  root=$(mktemp -d)
  trap 'rm -rf "$root"' RETURN
  mkdir -p "$root/bin"
  export SERVER_BOOTSTRAP_CURL_CONFIG="$root/curl.config"
  export SERVER_BOOTSTRAP_CURL_ARGS="$root/curl.args"
  export SERVER_BOOTSTRAP_DOWNLOADED_PATH="$root/downloaded.path"
  export SERVER_BOOTSTRAP_RESULT="$root/result"

  cat >"$root/bin/curl" <<'STUB'
#!/usr/bin/env bash
set -Eeuo pipefail
output=''
printf '%s\n' "$*" >"$SERVER_BOOTSTRAP_CURL_ARGS"
cat >"$SERVER_BOOTSTRAP_CURL_CONFIG"
while (( $# > 0 )); do
  case "$1" in
    --output)
      output=$2
      shift 2
      ;;
    *) shift ;;
  esac
done
[[ -n "$output" ]]
printf '%s\n' "$output" >"$SERVER_BOOTSTRAP_DOWNLOADED_PATH"
cat >"$output" <<'INSTALLER'
#!/usr/bin/env bash
set -Eeuo pipefail
[[ "${NODE_INSTALLER_TOKEN_FD:-}" == 9 ]]
IFS= read -r github_token <&9
printf '%s' "$github_token" >"$SERVER_BOOTSTRAP_RESULT"
INSTALLER
STUB
  chmod 755 "$root/bin/curl"

  printf '%s\n' 'bootstrap-token' | PATH="$root/bin:$PATH" bash "$SCRIPT_PATH" >/dev/null

  [[ "$(cat "$SERVER_BOOTSTRAP_RESULT")" == 'bootstrap-token' ]] || fail '一次性 Token 没有传给私有安装器'
  grep -q 'Authorization: Bearer bootstrap-token' "$SERVER_BOOTSTRAP_CURL_CONFIG" || fail '私有脚本下载没有使用 GitHub Token'
  grep -q 'Accept: application/vnd.github.raw+json' "$SERVER_BOOTSTRAP_CURL_CONFIG" || fail '私有脚本下载没有请求 raw 内容'
  grep -q 'https://api.github.com/repos/Theta-cloud/node-traffic-hub/contents/scripts/node-installer.sh?ref=master' "$SERVER_BOOTSTRAP_CURL_ARGS" || fail '私有脚本下载地址错误'
  downloaded_path=$(cat "$SERVER_BOOTSTRAP_DOWNLOADED_PATH")
  [[ ! -e "$downloaded_path" ]] || fail '临时安装器没有删除'
}

test_bootstrap_downloads_and_runs_private_installer
printf '%s\n' 'PASS'
