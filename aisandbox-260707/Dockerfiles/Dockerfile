FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    bash \
    curl \
    git \
    vim \
    htop \
    tree \
    jq \
    net-tools \
    iputils-ping \
    sudo \
    ca-certificates \
    build-essential \
    # opam \
    libgmp-dev \
    pkg-config \
    python3 \
    python3-pip \
    python3-venv \
    bubblewrap \
    socat \
    nodejs \
    npm \
    ripgrep \
    poppler-utils \
    && rm -rf /var/lib/apt/lists/*

# ── Set up UTF-8 locale ──
RUN apt-get update && apt-get install -y locales \
    && sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen \
    && locale-gen \
    && rm -rf /var/lib/apt/lists/*
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8
RUN useradd -m -s /bin/bash dev && echo "dev ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# ── Lean 4 (via elan, as dev user) ──
USER dev
WORKDIR /home/dev
RUN curl https://elan.lean-lang.org/elan-init.sh -sSf | sh -s -- -y --default-toolchain stable
ENV PATH="/home/dev/.elan/bin:${PATH}"

# ── Rocq (via opam) ──
# RUN opam init --disable-sandboxing --auto-setup -y \
#     && eval $(opam env) \
#     && opam install rocq-prover -y

# Source opam env on login
# RUN echo 'eval $(opam env)' >> /home/dev/.bashrc

# -- Iris build dependencies --
# RUN opam repo add coq-released https://coq.inria.fr/opam/released
# RUN opam repo add iris-dev https://gitlab.mpi-sws.org/iris/opam.git

# ── Claude Code (native installer) ──
RUN curl -fsSL https://claude.ai/install.sh | bash
ENV PATH="/home/dev/.local/bin:${PATH}"

# ── Claude Code sandboxing dependencies ──
# bubblewrap and socat are installed via apt above
# Install seccomp filter for blocking unix domain sockets (needs root for global npm)
USER root
RUN npm install -g @anthropic-ai/sandbox-runtime

USER dev
WORKDIR /home/dev

# Ensure Claude Code finds .claude.json at ~ (it stores it inside ~/.claude/)
RUN echo '[ -f ~/.claude/.claude.json ] && ln -sf ~/.claude/.claude.json ~/.claude.json' >> /home/dev/.bashrc

# ── Rocq-MCP (MCP server for the Rocq prover) ──
# Install coq-lsp with Petanque support (prerequisite)
# RUN eval $(opam env) \
#     && opam install lwt logs coq-lsp -y

# Install rocq-mcp Python package
# RUN pip install --break-system-packages git+https://github.com/llm4rocq/rocq-mcp.git

# ── Lean LSP MCP (MCP server for Lean theorem prover) ──
# Install uv (Python package manager, needed to run lean-lsp-mcp via uvx)
RUN curl -LsSf https://astral.sh/uv/install.sh | sh
ENV PATH="/home/dev/.local/bin:${PATH}"

# ── Mistral Vibe CLI ──
# Vibe requires Python 3.12+; bookworm-slim ships 3.11, so let uv manage a
# dedicated 3.12 runtime instead of touching the system Python.
# Installs the `vibe` and `vibe-acp` commands into ~/.local/bin (already on PATH).
RUN uv tool install mistral-vibe --python 3.12

# Pre-create the config/credentials dir so a fresh named volume mounted here
# initializes owned by dev (uid 1000) instead of root, so vibe can persist creds.
RUN mkdir -p /home/dev/.vibe

# Register MCP servers for Claude Code on first login
# (build-time registration doesn't persist — Claude Code recreates its config dir)
# RUN echo 'if ! claude mcp list 2>/dev/null | grep -q "rocq-mcp"; then claude mcp add rocq-mcp -- /home/dev/.local/bin/rocq-mcp 2>/dev/null; fi' >> /home/dev/.bashrc
RUN echo 'if ! claude mcp list 2>/dev/null | grep -q "lean-lsp"; then claude mcp add lean-lsp -- uvx lean-lsp-mcp 2>/dev/null; fi' >> /home/dev/.bashrc

CMD ["/bin/bash"]
