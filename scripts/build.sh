#!/usr/bin/env bash
# ============================================================
# 一键编译综合下载入口 (Git Bash / Linux bash)
# 使用方式:  ./build.sh
# 实际流程见同目录 run_all.tcl
# ============================================================
set -e

# ---------- Vivado 安装路径(可修改) ----------
VIVADO_BIN="D:/amd_fpga/2025.2/Vivado/bin"

# ---------- 自动推导脚本/工程路径 ----------
SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
TCL_SCRIPT="$SCRIPTS_DIR/run_all.tcl"

if [ ! -f "$VIVADO_BIN/vivado.bat" ]; then
    echo "[ERROR] 未找到 Vivado: $VIVADO_BIN"
    echo "        请检查 build.sh 中的 VIVADO_BIN 路径是否正确"
    exit 1
fi

if [ ! -f "$TCL_SCRIPT" ]; then
    echo "[ERROR] 未找到流程脚本: $TCL_SCRIPT"
    exit 1
fi

echo "============================================"
echo " 开始一键编译综合下载 ..."
echo " Vivado: $VIVADO_BIN"
echo " TCL   : $TCL_SCRIPT"
echo "============================================"

# Git Bash 下通过 cmd 调用 Windows 批处理脚本
cmd //c "$(cygpath -w "$VIVADO_BIN/vivado.bat")" -mode batch -source "$(cygpath -w "$TCL_SCRIPT")"

echo ""
echo "[OK] 全部完成。"
