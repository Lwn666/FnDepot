#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
INDEX_FILE="${REPO_ROOT}/fnpack.json"

APP_NAME="Orca"
VERSION=""
PLATFORM=""
DOWNLOAD_URL=""
CHANGELOG=""
OS_MIN_VERSION=""
FPK_PATH=""

usage() {
  cat <<'EOF'
用法:
  scripts/publish-fpk.sh <fpk-path> [选项]

选项:
  -a, --app <appname>        应用键名（默认: Orca）
  -v, --version <version>    版本号（默认尝试从 .fpk 内 manifest 或文件名解析）
  -p, --platform <arch>      架构键名: x86 | arm | all（默认尝试从 manifest 解析，回退 x86）
  -u, --url <download_url>   指定外部 download_url（例如 GitHub Release URL）；
                             不指定时自动复制到 ./<app>/fpk/<app>-<version>-<arch>.fpk
  -m, --changelog <text>     版本更新说明（默认保留现有 changelog，或从 manifest 读取）
      --os-min-version <ver> 最低系统版本（默认从 manifest 读取，或保留现有值）
  -h, --help                 显示帮助信息

示例:
  # 复制到仓库内 ./Orca/fpk/ 并更新 fnpack.json
  ./scripts/publish-fpk.sh /path/to/Orca.fpk --version 1.4.340

  # 使用 GitHub Release URL 并更新 fnpack.json（不复制 .fpk 到仓库）
  ./scripts/publish-fpk.sh /path/to/Orca-1.4.340-x86.fpk \
    --version 1.4.340 \
    --url https://github.com/Lwn666/fn-orca/releases/download/v1.4.340/Orca-1.4.340-x86.fpk \
    --changelog "更新说明"
EOF
}

die() {
  echo "错误: $*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -a|--app)
      [[ $# -ge 2 ]] || die "$1 需要参数"
      APP_NAME="$2"
      shift 2
      ;;
    -v|--version)
      [[ $# -ge 2 ]] || die "$1 需要参数"
      VERSION="$2"
      shift 2
      ;;
    -p|--platform)
      [[ $# -ge 2 ]] || die "$1 需要参数"
      PLATFORM="$2"
      shift 2
      ;;
    -u|--url)
      [[ $# -ge 2 ]] || die "$1 需要参数"
      DOWNLOAD_URL="$2"
      shift 2
      ;;
    -m|--changelog)
      [[ $# -ge 2 ]] || die "$1 需要参数"
      CHANGELOG="$2"
      shift 2
      ;;
    --os-min-version)
      [[ $# -ge 2 ]] || die "$1 需要参数"
      OS_MIN_VERSION="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    -*)
      die "未知选项: $1（使用 --help 查看用法）"
      ;;
    *)
      if [[ -z "${FPK_PATH}" ]]; then
        FPK_PATH="$1"
      else
        die "多余的位置参数: $1"
      fi
      shift
      ;;
  esac
done

[[ -n "${FPK_PATH}" ]] || { usage >&2; die "请提供本地 .fpk 文件路径"; }
[[ -f "${FPK_PATH}" ]] || die "找不到 .fpk 文件: ${FPK_PATH}"
[[ -f "${INDEX_FILE}" ]] || die "找不到索引文件: ${INDEX_FILE}"

command -v python3 >/dev/null 2>&1 || die "需要 python3"
command -v sha256sum >/dev/null 2>&1 || die "需要 sha256sum"

# 尝试从 .fpk 归档内的 manifest 读取元数据（不强制要求成功）
MANIFEST_CONTENT=""
if command -v tar >/dev/null 2>&1; then
  MANIFEST_CONTENT="$(tar -xOzf "${FPK_PATH}" ./manifest 2>/dev/null || tar -xOzf "${FPK_PATH}" manifest 2>/dev/null || tar -xOf "${FPK_PATH}" ./manifest 2>/dev/null || tar -xOf "${FPK_PATH}" manifest 2>/dev/null || true)"
fi

manifest_get() {
  local key="$1"
  [[ -n "${MANIFEST_CONTENT}" ]] || return 0
  printf '%s\n' "${MANIFEST_CONTENT}" | sed -n "s/^[[:space:]]*${key}[[:space:]]*=[[:space:]]*//p" | head -n 1 | sed 's/[[:space:]]*$//'
}

MANIFEST_VERSION="$(manifest_get version)"
MANIFEST_PLATFORM="$(manifest_get platform)"
MANIFEST_OS_MIN="$(manifest_get os_min_version)"
MANIFEST_CHANGELOG="$(manifest_get changelog)"

if [[ -z "${VERSION}" && -n "${MANIFEST_VERSION}" ]]; then
  VERSION="${MANIFEST_VERSION}"
fi
if [[ -z "${VERSION}" ]]; then
  BASE_NAME="$(basename "${FPK_PATH}")"
  if [[ "${BASE_NAME}" =~ ([0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?) ]]; then
    VERSION="${BASH_REMATCH[1]}"
  fi
fi
[[ -n "${VERSION}" ]] || die "无法自动识别版本号，请通过 --version 显式指定"

if [[ -z "${PLATFORM}" && -n "${MANIFEST_PLATFORM}" ]]; then
  PLATFORM="${MANIFEST_PLATFORM}"
fi
if [[ -z "${PLATFORM}" ]]; then
  PLATFORM="x86"
fi
case "${PLATFORM}" in
  x86|arm|all) ;;
  *) die "无效架构 '${PLATFORM}'，只允许 x86 | arm | all" ;;
esac

if [[ -z "${OS_MIN_VERSION}" && -n "${MANIFEST_OS_MIN}" ]]; then
  OS_MIN_VERSION="${MANIFEST_OS_MIN}"
fi
if [[ -z "${CHANGELOG}" && -n "${MANIFEST_CHANGELOG}" ]]; then
  CHANGELOG="${MANIFEST_CHANGELOG}"
fi

# 计算 SHA-256 与文件字节大小
SHA256="$(sha256sum "${FPK_PATH}" | awk '{print tolower($1)}')"
[[ "${SHA256}" =~ ^[0-9a-f]{64}$ ]] || die "SHA-256 计算结果异常: ${SHA256}"

if SIZE="$(stat -c '%s' "${FPK_PATH}" 2>/dev/null)"; then
  :
else
  SIZE="$(stat -f '%z' "${FPK_PATH}")"
fi
[[ "${SIZE}" =~ ^[0-9]+$ ]] || die "文件大小计算结果异常: ${SIZE}"

UPDATED_AT="$(TZ=Asia/Shanghai date --iso-8601=seconds)"

COPIED_TO=""
if [[ -z "${DOWNLOAD_URL}" ]]; then
  TARGET_DIR="${REPO_ROOT}/${APP_NAME}/fpk"
  TARGET_NAME="${APP_NAME}-${VERSION}-${PLATFORM}.fpk"
  TARGET_PATH="${TARGET_DIR}/${TARGET_NAME}"
  mkdir -p "${TARGET_DIR}"

  SRC_REAL="$(realpath "${FPK_PATH}")"
  DST_REAL="$(realpath -m "${TARGET_PATH}")"
  if [[ "${SRC_REAL}" != "${DST_REAL}" ]]; then
    cp -f "${FPK_PATH}" "${TARGET_PATH}"
    COPIED_TO="${TARGET_PATH}"
  fi
  DOWNLOAD_URL="./${APP_NAME}/fpk/${TARGET_NAME}"
fi

case "${DOWNLOAD_URL}" in
  http://*|https://*|./*|../*|/*) ;;
  *)
    # 允许无前缀相对路径，例如 Orca/fpk/foo.fpk
    if [[ "${DOWNLOAD_URL}" == *"://"* ]]; then
      die "不支持的 URL 协议: ${DOWNLOAD_URL}（仅允许 http/https 或相对路径）"
    fi
    ;;
esac

# 原子更新 fnpack.json
TMP_FILE="$(mktemp "${REPO_ROOT}/fnpack.json.tmp.XXXXXX")"
trap 'rm -f "${TMP_FILE}"' EXIT

python3 - "${INDEX_FILE}" "${TMP_FILE}" \
  "${APP_NAME}" "${VERSION}" "${PLATFORM}" "${DOWNLOAD_URL}" \
  "${SHA256}" "${SIZE}" "${UPDATED_AT}" "${CHANGELOG}" "${OS_MIN_VERSION}" <<'PY'
import json
import sys

(
    index_path,
    tmp_path,
    app_name,
    version,
    platform,
    download_url,
    sha256,
    size_str,
    updated_at,
    changelog,
    os_min_version,
) = sys.argv[1:]

with open(index_path, "r", encoding="utf-8") as f:
    data = json.load(f)

if data.get("schema_version") != "2":
    raise SystemExit("错误: fnpack.json 的 schema_version 必须是字符串 \"2\"")

apps = data.get("apps")
if not isinstance(apps, dict) or app_name not in apps:
    raise SystemExit(f"错误: fnpack.json 中不存在应用 '{app_name}'")

app = apps[app_name]
releases = app.setdefault("releases", {})
if not isinstance(releases, dict):
    raise SystemExit(f"错误: apps.{app_name}.releases 必须是对象")

existing_release = releases.get(version, {})
if not isinstance(existing_release, dict):
    raise SystemExit(f"错误: apps.{app_name}.releases.{version} 必须是对象")

release = dict(existing_release)
if changelog:
    release["changelog"] = changelog
elif not release.get("changelog"):
    release["changelog"] = f"更新至 {version}。"

release["updated_at"] = updated_at

if os_min_version:
    release["os_min_version"] = os_min_version

packages = dict(release.get("packages", {}))
existing_pkg = packages.get(platform, {})
if not isinstance(existing_pkg, dict):
    existing_pkg = {}

pkg = dict(existing_pkg)
pkg["download_url"] = download_url
pkg["sha256"] = sha256
pkg["size"] = int(size_str)

packages[platform] = pkg
release["packages"] = packages
releases[version] = release

with open(tmp_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
PY

mv "${TMP_FILE}" "${INDEX_FILE}"
trap - EXIT

if command -v jq >/dev/null 2>&1; then
  jq empty "${INDEX_FILE}"
fi

echo "已更新 ${INDEX_FILE}"
echo "  app          : ${APP_NAME}"
echo "  version      : ${VERSION}"
echo "  platform     : ${PLATFORM}"
echo "  download_url : ${DOWNLOAD_URL}"
echo "  sha256       : ${SHA256}"
echo "  size         : ${SIZE} bytes"
echo "  updated_at   : ${UPDATED_AT}"
if [[ -n "${COPIED_TO}" ]]; then
  echo "  copied_to    : ${COPIED_TO}"
fi
echo
echo "下一步检查并提交:"
echo "  jq empty fnpack.json && git status"
echo "  git add fnpack.json${COPIED_TO:+ \"${APP_NAME}/fpk/${APP_NAME}-${VERSION}-${PLATFORM}.fpk\"}"
echo "  git commit -m \"chore(${APP_NAME}): publish ${VERSION}\""
echo "  git push origin main"
