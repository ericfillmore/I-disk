#!/bin/bash
# 双击即可在 macOS 终端中启动 I disk
cd "$(dirname "$0")" || exit 1
exec /usr/bin/python3 udisk.py
