# hermes-instabox

Hermes Agent（Nous Research）在 InstaBox（vps1）上的持久化安装脚本。

## 为什么需要这个

InstaBox 只有 `/data/home` 在断电/挂起后还存在，其他路径（`/root`、`/usr`、`/opt`、`/tmp`）都会被清空。Hermes 官方安装脚本默认装到 `~/.hermes`（即 `/root/.hermes`）和 `~/.local/bin/hermes`，机器一挂起就全丢。

本脚本只做两件事：

1. 设 `HERMES_HOME=/data/home/hermes` 再调官方安装脚本，代码、配置、会话、记忆、技能、工具链全进 `/data/home/hermes`。
2. 把 `hermes` 启动命令的软链再建一份到 `/data/home/bin/hermes`，并在 `/data/home/hermes/restore.sh` 留一个 resume 后一键恢复脚本。

## 一键安装（在 InstaBox dev 上，root）

```bash
curl -fsSL https://raw.githubusercontent.com/coco202610/hermes-instabox/main/install-hermes-instabox.sh | bash
```

装完：

```bash
export PATH="/data/home/bin:$PATH"   # 或：bash /data/home/hermes/restore.sh
hermes setup                          # 选模型提供方
hermes --version && hermes doctor
```

## 说明

- 非交互安装（curl|bash 必须），模型向导跳过，装完用 `hermes setup` 再配。
- 默认跳过浏览器与 computer-use 驱动，保持安装轻量；以后用 `hermes pm install chromium` / `hermes pm install cua-driver` 补装。
- 每次 resume 后 `~/.local/bin` 会丢，跑一次 `bash /data/home/hermes/restore.sh` 即可恢复 `hermes` 命令。
