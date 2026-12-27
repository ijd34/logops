# 课程网站访问日志“一键部署、每天自动出报告”小系统

基于 Ubuntu 22.04 + Bash + Docker Compose。

## 1. 环境准备（首次）

```bash
sudo apt update
sudo apt install -y docker.io make
sudo apt install -y docker-compose-v2 || sudo apt install -y docker-compose-plugin
sudo usermod -aG docker "$USER"
newgrp docker
docker compose version
make --version | head -1
```

> 全程使用普通用户执行，不需要 root。容器内以非 root 用户 `appuser` 监听 80。

## 2. 三条命令交付

```bash
chmod +x init.sh analyze.sh deploy.sh check.sh rotate.sh
./init.sh
./deploy.sh
./check.sh
```

部署后访问（VM 内）：

- 站点：`http://127.0.0.1:<WEB_PORT>/`
- 报告目录：`http://127.0.0.1:<WEB_PORT>/report/`（含 `report.md`、`summary.csv`）
- 健康端点：`http://127.0.0.1:<WEB_PORT>/healthz`

VM 外浏览器访问请把 `127.0.0.1` 换成虚拟机 IP。

失败处理：`docker compose down` 后重新执行 `./deploy.sh`（不自动回滚）。

## 3. 目录结构

```text
logops/
├── init.sh
├── analyze.sh
├── deploy.sh
├── check.sh
├── rotate.sh
├── Makefile
├── Dockerfile
├── compose.yml
├── .env.example
├── .env
├── .gitignore
├── README.md
├── conf/
│   └── default.conf
├── data/
│   └── logs/
│       └── access.log
└── out/
```
