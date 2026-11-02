#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# xTerm Release Runner
# Reference: PinyinDic & Jimu run_release.sh
# Detects connected devices (HarmonyOS Pad / PC 2-in-1 / macOS Desktop),
# builds release package for target platform, installs, and launches.
# ---------------------------------------------------------------------------

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARMONY_DIR="$ROOT_DIR/harmony"
MAC_DIR="$ROOT_DIR/mac"

# Default configuration values
DEVICE_TYPE=""
DEVICE_ID=""
SHOW_SIMULATOR=false
BUILD_MODE="${BUILD_MODE:-release}"
CONFIGURATION="${CONFIGURATION:-Release}"
BUILD_APP=1
LAUNCH_APP=1
DRY_RUN=false

# Tool path resolution
PYTHON_BIN="${PYTHON_BIN:-python3}"

# HarmonyOS SDK 环境变量配置
if [ -z "${HOS_SDK_HOME:-}" ] || [ ! -d "$HOS_SDK_HOME" ]; then
  if [ -d "$HOME/Library/Huawei/CommandLineTools/current/sdk" ]; then
    export HOS_SDK_HOME="$HOME/Library/Huawei/CommandLineTools/current/sdk"
  elif [ -d "/Applications/DevEco-Studio.app/Contents/sdk" ]; then
    export HOS_SDK_HOME="/Applications/DevEco-Studio.app/Contents/sdk"
  fi
fi
if [ -n "${HOS_SDK_HOME:-}" ]; then
  export DEVECO_SDK_HOME="$HOS_SDK_HOME"
  export OHOS_SDK_HOME="$HOS_SDK_HOME"
fi

if [ -d "$HOME/Library/Huawei/CommandLineTools/current/bin" ]; then
  export PATH="$HOME/Library/Huawei/CommandLineTools/current/bin:$PATH"
fi
if [ -d "${HOS_SDK_HOME:-}/default/openharmony/toolchains" ]; then
  export PATH="${HOS_SDK_HOME}/default/openharmony/toolchains:$PATH"
fi

log() { printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
err() { printf '\n[ERROR] %s\n' "$*" >&2; }

usage() {
  cat <<'EOF'
使用方法: ./run_release.sh [options] [ohos|harmony|mac|macos]

选项:
  -d, --device <id>        指定目标设备 ID / 序列号
  -s, --simulator          包含模拟器设备
  -c, --configuration <n>  构建配置（默认 Release）
      --debug              使用 Debug 模式构建
      --no-build           跳过构建步骤，直接安装或运行现有产物
      --no-launch          安装或构建后不自动启动应用
      --dry-run            仅检测设备与环境，不执行实际构建和安装
  -h, --help               显示帮助信息

支持平台:
  ohos | harmony           HarmonyOS 原生应用 (ArkTS / hvigorw, 支持 Tablet / 2in1)
  mac  | macos             macOS 桌面终端应用 (Swift Package / xTerm.app)

示例:
  ./run_release.sh                       自动检测已连接设备并执行构建安装
  ./run_release.sh ohos                  在 HarmonyOS 设备上构建安装
  ./run_release.sh mac                   构建并在本地启动 macOS 版 xTerm.app
  ./run_release.sh -d 4UQ9K25530058677   指定 HarmonyOS 设备序列号
  ./run_release.sh --debug               以 Debug 模式构建并运行
  ./run_release.sh --dry-run             查看检测到的设备和准备执行的操作
EOF
}

resolve_command() {
  local name="$1"
  shift
  local candidate
  for candidate in "$@"; do
    if [[ -n "$candidate" && -x "$candidate" ]]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  if command -v "$name" >/dev/null 2>&1; then
    command -v "$name"
    return 0
  fi
  return 1
}

resolve_hdc() {
  local resolved
  resolved="$(resolve_command "hdc" \
    "${HDC_BIN:-}" \
    "$HOME/Library/Huawei/CommandLineTools/current/sdk/default/openharmony/toolchains/hdc" \
    "$HOME/Library/Huawei/CommandLineTools/6.1.1.300/sdk/default/openharmony/toolchains/hdc" \
    "/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/hdc" \
    "$HOME/Library/OpenHarmony/Sdk/15/toolchains/hdc")" || true
  printf '%s' "$resolved"
}

resolve_hvigorw() {
  local resolved
  resolved="$(resolve_command "hvigorw" \
    "${HVIGORW_BIN:-}" \
    "$HOME/Library/Huawei/CommandLineTools/current/bin/hvigorw" \
    "$HOME/Library/Huawei/CommandLineTools/6.1.1.300/bin/hvigorw" \
    "/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw")" || true
  printf '%s' "$resolved"
}

# ---------------------------------------------------------------------------
# Device Scanning
# ---------------------------------------------------------------------------

scan_devices() {
  local include_simulator="$1"
  local platform_filter="${2:-}"
  local hdc_bin=""
  if [[ -z "$platform_filter" || "$platform_filter" == "ohos" ]]; then
    hdc_bin="$(resolve_hdc)"
  fi

  "$PYTHON_BIN" - "$include_simulator" "$hdc_bin" "$platform_filter" "$MAC_DIR" <<'PY'
import os
import platform
import subprocess
import sys

include_simulator = sys.argv[1] == "true"
hdc_bin = sys.argv[2]
platform_filter = sys.argv[3] if len(sys.argv) > 3 else ""
mac_dir = sys.argv[4] if len(sys.argv) > 4 else ""

candidates = []

# 1. Scan local macOS Desktop when running on Darwin
if (not platform_filter or platform_filter == "mac") and sys.platform == "darwin" and os.path.isdir(mac_dir):
    mac_name = f"My Mac ({platform.machine()})"
    try:
        res = subprocess.run(["scutil", "--get", "ComputerName"], capture_output=True, text=True, timeout=2)
        if res.returncode == 0 and res.stdout.strip():
            mac_name = f"{res.stdout.strip()} ({platform.machine()})"
    except Exception:
        pass
    candidates.append({
        "platform": "mac",
        "id": "macos",
        "name": mac_name,
        "detail": "Local macOS"
    })

# 2. Scan HarmonyOS devices via hdc
if hdc_bin and (not platform_filter or platform_filter == "ohos"):
    found = False
    try:
        res = subprocess.run([hdc_bin, "list", "targets", "-v"], capture_output=True, text=True, timeout=5)
        for line in res.stdout.splitlines():
            line = line.strip()
            if not line or line.startswith("[Empty]"):
                continue
            parts = line.split()
            if len(parts) >= 3 and "Connected" in parts:
                dev_id = parts[0]
                found = True
                candidates.append({
                    "platform": "ohos",
                    "id": dev_id,
                    "name": f"HarmonyOS Device ({dev_id})",
                    "detail": "Connected"
                })
    except Exception:
        pass
    if not found:
        try:
            res = subprocess.run([hdc_bin, "list", "targets"], capture_output=True, text=True, timeout=5)
            for line in res.stdout.splitlines():
                line = line.strip()
                if not line or line.startswith("[Empty]"):
                    continue
                dev_id = line.split()[0]
                candidates.append({
                    "platform": "ohos",
                    "id": dev_id,
                    "name": f"HarmonyOS Device ({dev_id})",
                    "detail": "hdc"
                })
        except Exception:
            pass

for c in candidates:
    print(f"{c['platform']}\t{c['id']}\t{c['name']}\t{c['detail']}")
PY
}

# ---------------------------------------------------------------------------
# Argument Parsing
# ---------------------------------------------------------------------------

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -d|--device)
        [[ $# -ge 2 ]] || { err "缺少 -d 后的设备 ID"; exit 1; }
        DEVICE_ID="$2"
        shift 2
        ;;
      -s|--simulator)
        SHOW_SIMULATOR=true
        shift
        ;;
      -c|--configuration)
        [[ $# -ge 2 ]] || { err "缺少 -c 后的配置名称"; exit 1; }
        CONFIGURATION="$2"
        BUILD_MODE="$(echo "$2" | tr '[:upper:]' '[:lower:]')"
        shift 2
        ;;
      --debug)
        CONFIGURATION="Debug"
        BUILD_MODE="debug"
        shift
        ;;
      --no-build)
        BUILD_APP=0
        shift
        ;;
      --no-launch)
        LAUNCH_APP=0
        shift
        ;;
      --dry-run)
        DRY_RUN=true
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      ohos|harmony)
        DEVICE_TYPE="ohos"
        shift
        ;;
      mac|macos)
        DEVICE_TYPE="mac"
        shift
        ;;
      *)
        err "未知参数: $1"
        usage >&2
        exit 1
        ;;
    esac
  done
}

# ---------------------------------------------------------------------------
# Device Selection Logic
# ---------------------------------------------------------------------------

choose_device() {
  if [[ "$DEVICE_TYPE" == "mac" ]]; then
    DEVICE_ID="macos"
    SELECTED_NAME="Local macOS Desktop"
    SELECTED_DETAIL="Local macOS"
    log "💻 已选择目标平台: macOS ($SELECTED_NAME)"
    return 0
  fi

  log "🔍 正在扫描可用设备 (macOS / HarmonyOS)..."
  local raw_candidates
  raw_candidates="$(scan_devices "$SHOW_SIMULATOR" "$DEVICE_TYPE")"

  # Filter by requested platform if specified
  local filtered_candidates=""
  if [[ -n "$DEVICE_TYPE" ]]; then
    while IFS=$'\t' read -r c_plat c_id c_name c_detail; do
      [[ -z "$c_plat" ]] && continue
      if [[ "$DEVICE_TYPE" == "$c_plat" ]]; then
        filtered_candidates="${filtered_candidates}${c_plat}"$'\t'"${c_id}"$'\t'"${c_name}"$'\t'"${c_detail}"$'\n'
      fi
    done <<< "$raw_candidates"
  else
    filtered_candidates="$raw_candidates"
  fi

  # Filter by requested DEVICE_ID if specified
  if [[ -n "$DEVICE_ID" ]]; then
    local matched=()
    while IFS=$'\t' read -r c_plat c_id c_name c_detail; do
      [[ -z "$c_plat" ]] && continue
      if [[ "$c_id" == "$DEVICE_ID" || "$c_name" == *"$DEVICE_ID"* || ("$c_plat" == "mac" && ("$DEVICE_ID" == "mac" || "$DEVICE_ID" == "macos" || "$DEVICE_ID" == "localhost" || "$DEVICE_ID" == "local")) ]]; then
        matched+=("${c_plat}"$'\t'"${c_id}"$'\t'"${c_name}"$'\t'"${c_detail}")
      fi
    done <<< "$filtered_candidates"

    if [[ "${#matched[@]}" -gt 0 ]]; then
      IFS=$'\t' read -r DEVICE_TYPE DEVICE_ID SELECTED_NAME SELECTED_DETAIL <<< "${matched[0]}"
      log "📱 匹配到指定设备: $SELECTED_NAME ($DEVICE_TYPE) - $DEVICE_ID"
      return 0
    else
      if [[ -z "$DEVICE_TYPE" ]]; then
        if [[ "$DEVICE_ID" == "mac" || "$DEVICE_ID" == "macos" || "$DEVICE_ID" == "localhost" || "$DEVICE_ID" == "local" ]]; then
          DEVICE_TYPE="mac"
        else
          DEVICE_TYPE="ohos"
        fi
      fi
      log "📱 使用指定设备 ID: $DEVICE_ID (平台: $DEVICE_TYPE)"
      return 0
    fi
  fi

  # Count candidates
  local candidates_array=()
  while IFS=$'\t' read -r c_plat c_id c_name c_detail; do
    [[ -z "$c_plat" ]] && continue
    candidates_array+=("${c_plat}"$'\t'"${c_id}"$'\t'"${c_name}"$'\t'"${c_detail}")
  done <<< "$filtered_candidates"

  local count="${#candidates_array[@]}"

  if [[ "$count" -eq 0 ]]; then
    if [[ "$DRY_RUN" == true ]]; then
      log "DRY RUN: 未检测到已连接的 HarmonyOS 设备。可连接设备或使用 './run_release.sh mac'。"
      exit 0
    fi

    if [[ -z "$DEVICE_TYPE" ]]; then
      echo ""
      echo "⚠️ 未检测到已连接的 HarmonyOS 真机设备。"
      echo "💡 可选操作:"
      echo "  1) 连接 HarmonyOS 设备（开启开发者模式及 USB 调试）并重试"
      echo "  2) 使用 './run_release.sh mac' 构建并运行本地 macOS 桌面版"
      echo ""
      if [ -t 0 ]; then
        printf '是否现在构建并启动 macOS 桌面版？(y/N): '
        local answer=""
        read -r -t 15 answer || true
        if [[ "$answer" == "y" || "$answer" == "Y" ]]; then
          DEVICE_TYPE="mac"
          DEVICE_ID="localhost"
          SELECTED_NAME="Local macOS Desktop"
          SELECTED_DETAIL="macOS"
          return 0
        fi
      fi
    else
      err "未检测到已连接的 HarmonyOS 设备。"
      echo "💡 提示:"
      echo "  - 确保设备已开启开发者模式并连接 USB"
      echo "  - 执行 'hdc list targets -v' 检查设备连接状态"
      echo "  - 或使用 '-d <id>' 直接指定目标设备序列号"
    fi
    exit 1
  fi

  if [[ "$count" -eq 1 ]]; then
    IFS=$'\t' read -r DEVICE_TYPE DEVICE_ID SELECTED_NAME SELECTED_DETAIL <<< "${candidates_array[0]}"
    log "📱 自动选择唯一检测到的设备: $SELECTED_NAME [$DEVICE_TYPE] ($DEVICE_ID)"
    return 0
  fi

  echo ""
  echo "📱 检测到多个可用设备，请选择目标设备："
  local idx=1
  for entry in "${candidates_array[@]}"; do
    IFS=$'\t' read -r c_plat c_id c_name c_detail <<< "$entry"
    printf "  [%d] %s (%s) - %s [%s]\n" "$idx" "$c_name" "$c_plat" "$c_id" "$c_detail"
    idx=$((idx + 1))
  done

  local choice
  printf '请输入序号 (1-%d, 或输入 "q" 退出): ' "$count"
  read -r choice

  if [[ "$choice" == "q" || "$choice" == "Q" ]]; then
    log "用户取消操作。"
    exit 0
  fi

  if ! [[ "$choice" =~ ^[0-9]+$ ]] || [[ "$choice" -lt 1 || "$choice" -gt "$count" ]]; then
    err "无效的选择: $choice"
    exit 1
  fi

  local selected_entry="${candidates_array[$((choice - 1))]}"
  IFS=$'\t' read -r DEVICE_TYPE DEVICE_ID SELECTED_NAME SELECTED_DETAIL <<< "$selected_entry"
  log "📱 已选择设备: $SELECTED_NAME [$DEVICE_TYPE] ($DEVICE_ID)"
}

# ---------------------------------------------------------------------------
# Platform Build & Deploy Handlers
# ---------------------------------------------------------------------------

run_harmony() {
  local hdc_bin hvigorw_bin
  hdc_bin="$(resolve_hdc)"
  hvigorw_bin="$(resolve_hvigorw)"

  [[ -n "$hdc_bin" ]] || { err "未找到 hdc 工具，请确保安装了 HarmonyOS SDK 或 DevEco Studio。"; exit 1; }
  [[ -n "$hvigorw_bin" ]] || { err "未找到 hvigorw 构建工具，请确保安装了 DevEco Studio / CommandLineTools。"; exit 1; }

  local app_scope_json="$HARMONY_DIR/AppScope/app.json5"
  local module_json="$HARMONY_DIR/entry/src/main/module.json5"
  local bundle_name="com.youdroid.xterm"
  local ability_name="EntryAbility"
  local module_name="entry"
  local harmony_build_mode="$BUILD_MODE"

  if [[ -f "$app_scope_json" ]]; then
    local parsed_bundle
    parsed_bundle="$(sed -nE 's/.*"bundleName"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$app_scope_json" | head -n 1 || true)"
    [[ -n "$parsed_bundle" ]] && bundle_name="$parsed_bundle"
  fi
  if [[ -f "$module_json" ]]; then
    local parsed_ability parsed_module
    parsed_ability="$(sed -nE 's/.*"mainElement"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$module_json" | head -n 1 || true)"
    parsed_module="$(sed -nE 's/.*"name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$module_json" | head -n 1 || true)"
    [[ -n "$parsed_ability" ]] && ability_name="$parsed_ability"
    [[ -n "$parsed_module" ]] && module_name="$parsed_module"
  fi

  log "🚀 目标平台: HarmonyOS (ArkTS - Pad / 2in1)"
  log "📦 Bundle ID: $bundle_name, Ability: $ability_name"
  log "📱 目标设备: $DEVICE_ID"
  log "⚙️ 构建模式: $harmony_build_mode"

  local build_profile="$HARMONY_DIR/build-profile.json5"
  if [[ -f "$build_profile" ]]; then
    local current_signing
    current_signing="$(sed -nE 's/.*"signingConfig"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$build_profile" | head -n 1 || true)"
    if [[ "$current_signing" == "dis" ]]; then
      log "⚠️ 警告: harmony/build-profile.json5 中的 signingConfig 当前为 'dis' (发布证书)。"
      log "   真机通过 hdc 侧载安装通常会因签名未受信任 (code:9568322) 失败，建议使用 debug 签名配置。"
    fi
  fi

  if [[ "$DRY_RUN" == true ]]; then
    log "DRY RUN: 将在 $HARMONY_DIR 执行 '$hvigorw_bin assembleHap -p buildMode=$harmony_build_mode'，然后通过 hdc 安装并启动。"
    return 0
  fi

  if [[ "$BUILD_APP" -eq 1 ]]; then
    log "🔨 开始编译 HarmonyOS HAP (buildMode=$harmony_build_mode) ..."
    (
      cd "$HARMONY_DIR"
      "$hvigorw_bin" assembleHap -p buildMode="$harmony_build_mode"
    )
  else
    log "⏩ 跳过编译，使用现有 HAP 产物..."
  fi

  local hap_output_dir="$HARMONY_DIR/entry/build/default/outputs/default"
  local hap_file
  hap_file="$(find "$hap_output_dir" -maxdepth 1 -type f -name '*-signed.hap' | head -n 1 || true)"
  if [[ -z "$hap_file" ]]; then
    hap_file="$(find "$hap_output_dir" -maxdepth 1 -type f -name '*-unsigned.hap' | head -n 1 || true)"
  fi

  [[ -n "$hap_file" && -f "$hap_file" ]] || {
    err "未在 $hap_output_dir 找到 HAP 产物，请检查构建日志。"
    exit 1
  }

  log "📲 正在安装 $hap_file 到设备 $DEVICE_ID ..."
  local install_output
  install_output="$("$hdc_bin" -t "$DEVICE_ID" install -r "$hap_file" 2>&1 || true)"
  printf '%s\n' "$install_output"
  if ! printf '%s\n' "$install_output" | grep -qi 'install bundle successfully'; then
    if printf '%s\n' "$install_output" | grep -q '9568322'; then
      err "安装失败: 签名校验不通过 (code:9568322, signature verification failed due to not trusted app source)。"
      err "真机通过 hdc 安装要求使用包含当前设备 UDID 的 Debug 签名配置，不能使用 dis 发布签名。"
      err "请将 harmony/build-profile.json5 中的 signingConfig 改为 debug。"
    else
      err "安装失败，hdc 返回错误。"
    fi
    exit 1
  fi

  if [[ "$LAUNCH_APP" -eq 1 ]]; then
    log "🚀 正在启动应用: $bundle_name / $ability_name ..."
    "$hdc_bin" -t "$DEVICE_ID" shell aa force-stop "$bundle_name" >/dev/null 2>&1 || true
    local launch_output
    launch_output="$("$hdc_bin" -t "$DEVICE_ID" shell aa start -a "$ability_name" -b "$bundle_name" -m "$module_name" 2>&1 || true)"
    printf '%s\n' "$launch_output"
    if printf '%s\n' "$launch_output" | grep -qi 'start ability successfully'; then
      log "✅ HarmonyOS Release 应用已成功安装并启动！"
    else
      log "⚠️ 应用已安装，启动返回: $launch_output (如锁屏请解锁设备)"
    fi
  else
    log "✅ HarmonyOS Release 应用已成功安装！"
  fi
}

run_mac() {
  log "🚀 目标平台: macOS ($CONFIGURATION)"

  if [[ "$DRY_RUN" == true ]]; then
    log "DRY RUN: 将在 $MAC_DIR 执行 './scripts/build_app.sh'，然后启动 output/xTerm.app。"
    return 0
  fi

  if [[ "$BUILD_APP" -eq 1 ]]; then
    log "🔨 正在构建 macOS 应用 ($CONFIGURATION) ..."
    (
      cd "$MAC_DIR"
      ./scripts/build_app.sh --install
    )
  else
    log "⏩ 跳过编译，使用现有产物..."
  fi

  local app_bundle="/Applications/xTerm.app"
  [[ -d "$app_bundle" ]] || app_bundle="$MAC_DIR/output/xTerm.app"
  [[ -d "$app_bundle" ]] || {
    err "未找到 macOS app 产物: $app_bundle"
    exit 1
  }

  if [[ "$LAUNCH_APP" -eq 1 ]]; then
    log "🚀 正在启动本地应用: $app_bundle ..."
    pkill -x "xTerm" >/dev/null 2>&1 || true
    sleep 0.5
    open "$app_bundle"
    log "✅ macOS 版 xTerm.app 已成功启动！"
  else
    log "✅ macOS 版 xTerm.app 构建完成: $app_bundle"
  fi
}

# ---------------------------------------------------------------------------
# Main Entry Point
# ---------------------------------------------------------------------------

main() {
  parse_args "$@"
  choose_device

  case "$DEVICE_TYPE" in
    ohos|harmony)
      run_harmony
      ;;
    mac)
      run_mac
      ;;
    *)
      err "未知的目标平台类型: $DEVICE_TYPE"
      exit 1
      ;;
  esac
}

main "$@"
