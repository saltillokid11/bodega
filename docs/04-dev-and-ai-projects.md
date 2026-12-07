# 04. Hosting Coding, Playwright & AI Projects

With 16GB DDR4 RAM, a 1TB SSD, and Debian 12 + XFCE running 24/7, your HP ProDesk 600 G3 Mini is an ideal always-on dev server for **Playwright automation**, **AI agents/workflows**, and **web apps**.

---

## 1. Remote Development Workflow

With SSH and Tailscale configured, you never need to sit physically in front of the server to code on it:
- **VS Code / Cursor / Antigravity Remote-SSH**: Connect directly to `ssh homeserver` and edit/run files in `/home/tanner/projects` as if they were on your local laptop.
- **Tmux / Zellij**: Keep terminal sessions alive across disconnects:
  ```bash
  sudo apt install -y tmux git build-essential curl jq htop
  ```

---

## 2. Core Language Runtimes (Python & Node.js)

### A. Python via `uv` (Fast Python & Package Manager)
Avoid polluting Debian's system Python (`/usr/bin/python3`). Install `uv` to manage Python versions (`3.11`, `3.12`, `3.13`) and virtual environments effortlessly:

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
source $HOME/.local/bin/env

# Create a new project or virtualenv anytime:
uv python install 3.12
```

### B. Node.js via `fnm` or `nvm`
```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash
source ~/.bashrc
nvm install --lts
```

---

## 3. Running Playwright Projects on the Home Server

Your server supports **three great ways** to run Playwright:

### Mode A: Headless Playwright (Fastest, Minimal RAM)
Install system browser dependencies once on Debian 12, and Playwright can run Chromium, Firefox, and WebKit headlessly in the background:

```bash
# For Node.js Playwright projects
npx playwright install --with-deps chromium

# Or for Python Playwright projects
uv run playwright install --with-deps chromium
```

### Mode B: Headed Playwright on XFCE or Virtual Display (`Xvfb`)
Some websites detect headless browsers and require `headless: false`. Because you installed **XFCE**, you can either:
1. Run headed browsers directly inside your XFCE session (`DISPLAY=:0`), OR
2. Use `xvfb-run` so a `headless: false` browser runs invisibly in a virtual X11 framebuffer over SSH:
   ```bash
   sudo apt install -y xvfb
   xvfb-run --auto-servernum npx playwright test
   ```

### Mode C: Containerized Playwright Server / Browserless
If you want multiple apps or AI agents to connect to a persistent browser over WebSocket:
```bash
docker run -d \
  --name playwright-server \
  --restart unless-stopped \
  --ipc=host \
  -p 3000:3000 \
  mcr.microsoft.com/playwright:v1.50.0-noble \
  /bin/sh -c "npx -y playwright@1.50.0 run-server --port 3000 --host 0.0.0.0"
```

---

## 4. AI Projects on the i5-7500T (16GB RAM)

### What Fits Best on This Hardware?
The Intel Core i5-7500T has **4 cores (no hyperthreading)** and **16GB DDR4 system RAM**, without a discrete NVIDIA GPU. Here is how to get the best performance for AI projects:

1. **Cloud LLM Agents, RAG Pipelines & Automation Bots (Sweet Spot)**
   - Running Python/TypeScript AI agents (Gemini API, OpenAI API, Anthropic API, LangChain, CrewAI, Telegram/Discord bots, MCP servers) uses almost zero CPU and runs 24/7 with rock-solid reliability.
   - Vector databases like **Qdrant**, **ChromaDB**, or **pgvector** (already running for Immich!) perform great on the 1TB SSD and 16GB RAM.
2. **Small Local LLMs & Embeddings via Ollama (CPU Inference)**
   - If you want 100% local models via [Ollama](https://ollama.com/), stick to **1B to 3B parameter quantized models** (or embedding models like `nomic-embed-text`):
     ```bash
     curl -fsSL https://ollama.com/install.sh | sh
     ollama run llama3.2:3b
     ollama pull nomic-embed-text
     ```
   - Expect ~8–15 tokens/sec on 3B Q4_K_M models using CPU DDR4 bandwidth. Avoid 8B+ models for real-time chat as they will saturate all 4 cores during Jellyfin playback.

---

## 5. Running Coding Projects 24/7 (`systemd` User Services)

To keep a Python AI bot, Playwright scheduler, or Node.js web server running permanently in the background (and auto-restarting on crash or reboot), create a `systemd` service:

```bash
mkdir -p ~/.config/systemd/user

cat << 'EOF' > ~/.config/systemd/user/my-ai-agent.service
[Unit]
Description=My AI / Playwright Project
After=network-online.target

[Service]
Type=simple
WorkingDirectory=/home/tanner/projects/my-ai-agent
ExecStart=/home/tanner/.local/bin/uv run python main.py
Restart=always
RestartSec=10
EnvironmentFile=/home/tanner/projects/my-ai-agent/.env

[Install]
WantedBy=default.target
EOF

# Enable lingering so user services run even when you aren't logged in via SSH
sudo loginctl enable-linger $USER

# Start and enable the service
systemctl --user daemon-reload
systemctl --user enable --now my-ai-agent.service
systemctl --user status my-ai-agent.service
```
