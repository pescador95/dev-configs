#!/usr/bin/env bash
#
# Configura o comando `code` para abrir o OpenIDEA.
# Detecta o ambiente, verifica se o OpenIDEA está instalado e, se necessário,
# realiza a instalação automática. Depois, cria o atalho `code`.
#
# Uso: ./setup-code-openidea.sh
#

set -euo pipefail

# --- Configurações globais --------------------------------------------------
OPENIDEA_WIN_PATH="C:\\Program Files\\OpenIDEA\\openidea.exe"   # Windows (Git Bash) e WSL
OPENIDEA_LINUX_PATH="/opt/openidea/bin/openidea.sh"              # Linux nativo (ajuste se necessário)
WIN_BIN_DIR="/c/Tools/bin"                                       # Pasta do code.cmd no Windows (via Git Bash)
WIN_BIN_DIR_WIN="C:\\Tools\\bin"                                 # Mesmo caminho no formato Windows

# URL base para download da versão mais recente (API do GitHub)
GITHUB_API="https://api.github.com/repos/l0ng-ai/openidea/releases/latest"

# --- Funções auxiliares -----------------------------------------------------

log() { echo "[setup-code] $*"; }
warn() { echo "[setup-code] AVISO: $*" >&2; }
error() { echo "[setup-code] ERRO: $*" >&2; exit 1; }

# Detecta o ambiente: windows, wsl, linux ou unknown
detect_env() {
    if [[ -n "${MSYSTEM:-}" ]] || [[ "$(uname -s)" == MINGW* ]] || [[ "$(uname -s)" == MSYS* ]] || [[ "$(uname -s)" == CYGWIN* ]]; then
        echo "windows"
        return
    fi
    if [[ -n "${WSL_DISTRO_NAME:-}" ]] || [[ -n "${WSL_INTEROP:-}" ]] || grep -qi microsoft /proc/version 2>/dev/null; then
        echo "wsl"
        return
    fi
    if [[ "$(uname -s)" == Linux ]]; then
        echo "linux"
        return
    fi
    echo "unknown"
}

# Obtém a URL de download mais recente para uma plataforma/arquitetura.
# Uso: get_download_url "windows" "x64"  ou  get_download_url "linux" "amd64"
get_download_url() {
    local platform="$1" arch="$2"
    local pattern
    case "$platform" in
        windows) pattern="OpenIDEA_.*_${arch}-setup\\.exe" ;;
        linux)   pattern="OpenIDEA_.*_${arch}\\.deb" ;;
        *)       error "Plataforma desconhecida: $platform" ;;
    esac
    # Usa a API do GitHub para obter o link de download mais recente
    curl -fsSL "$GITHUB_API" | grep -oE "https://[^\"]*${pattern}" | head -n1
}

# --- Verificação e instalação: Windows (Git Bash) ---------------------------

check_and_install_windows() {
    log "Verificando OpenIDEA no Windows..."

    # Verifica se o executável já existe no caminho padrão
    if [[ -f "/c/Program Files/OpenIDEA/openidea.exe" ]]; then
        log "OpenIDEA já está instalado em C:\\Program Files\\OpenIDEA\\openidea.exe"
        return 0
    fi

    log "OpenIDEA não encontrado. Iniciando instalação automática..."

    local url
    url=$(get_download_url "windows" "x64")
    if [[ -z "$url" ]]; then
        error "Não foi possível obter a URL de download do OpenIDEA para Windows."
    fi
    log "Baixando: $url"

    local tmp_installer
    tmp_installer=$(mktemp --suffix=.exe)
    curl -fsSL -o "$tmp_installer" "$url"

    log "Executando instalador silencioso (NSIS /S)..."
    # O instalador NSIS aceita /S para instalação silenciosa.
    # A flag /D pode ser usada para definir o diretório, mas usamos o padrão.
    # É necessária elevação (UAC) – o instalador a solicitará automaticamente.
    "$tmp_installer" /S

    rm -f "$tmp_installer"

    if [[ -f "/c/Program Files/OpenIDEA/openidea.exe" ]]; then
        log "Instalação concluída com sucesso."
    else
        error "A instalação parece ter falhado. Verifique manualmente."
    fi
}

# --- Verificação e instalação: WSL ------------------------------------------

check_and_install_wsl() {
    log "Verificando OpenIDEA no Windows (a partir do WSL)..."

    local win_exe="/mnt/c/Program Files/OpenIDEA/openidea.exe"
    if [[ -f "$win_exe" ]]; then
        log "OpenIDEA já está instalado no Windows."
        return 0
    fi

    log "OpenIDEA não encontrado no Windows. Instalando via PowerShell..."

    local url
    url=$(get_download_url "windows" "x64")
    if [[ -z "$url" ]]; then
        error "Não foi possível obter a URL de download do OpenIDEA para Windows."
    fi

    # Usa o PowerShell do Windows para baixar e executar o instalador silencioso
    powershell.exe -NoProfile -Command "
        \$url = '${url}'
        \$tmp = [System.IO.Path]::GetTempFileName() + '.exe'
        Invoke-WebRequest -Uri \$url -OutFile \$tmp
        Start-Process -FilePath \$tmp -ArgumentList '/S' -Wait
        Remove-Item \$tmp -Force
    "

    if [[ -f "$win_exe" ]]; then
        log "Instalação concluída com sucesso."
    else
        error "A instalação parece ter falhado. Verifique manualmente."
    fi
}

# --- Verificação e instalação: Linux nativo ---------------------------------

check_and_install_linux() {
    log "Verificando OpenIDEA no Linux..."

    if [[ -f "$OPENIDEA_LINUX_PATH" ]]; then
        log "OpenIDEA já está instalado em $OPENIDEA_LINUX_PATH"
        return 0
    fi

    log "OpenIDEA não encontrado. Iniciando instalação automática..."

    local arch
    arch=$(uname -m)
    case "$arch" in
        x86_64) arch="amd64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) error "Arquitetura não suportada: $arch" ;;
    esac

    local url
    url=$(get_download_url "linux" "$arch")
    if [[ -z "$url" ]]; then
        error "Não foi possível obter a URL de download do OpenIDEA para Linux."
    fi
    log "Baixando: $url"

    local tmp_deb
    tmp_deb=$(mktemp --suffix=.deb)
    curl -fsSL -o "$tmp_deb" "$url"

    log "Instalando pacote .deb..."
    sudo apt install -y "$tmp_deb"

    rm -f "$tmp_deb"

    # Verifica novamente (o caminho pode variar dependendo da instalação)
    if [[ -f "$OPENIDEA_LINUX_PATH" ]] || command -v openidea &>/dev/null; then
        log "Instalação concluída com sucesso."
    else
        warn "Instalação concluída, mas o executável não foi encontrado em $OPENIDEA_LINUX_PATH."
        warn "Verifique o caminho real e ajuste OPENIDEA_LINUX_PATH no script."
    fi
}

# --- Configuração do atalho `code` (após a instalação) ----------------------

setup_windows_shortcut() {
    log "Configurando atalho 'code' no Windows..."

    mkdir -p "$WIN_BIN_DIR"
    local code_cmd="${WIN_BIN_DIR}/code.cmd"
    cat > "$code_cmd" <<EOF
@echo off
"${OPENIDEA_WIN_PATH}" %*
EOF
    log "Criado: $code_cmd"

    # Adiciona C:\Tools\bin ao PATH do usuário (via PowerShell, de forma segura)
    powershell.exe -NoProfile -Command "
        \$dir = 'C:\\Tools\\bin'
        \$oldPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        if (\$oldPath -notlike \"*\$dir*\") {
            \$newPath = if ([string]::IsNullOrEmpty(\$oldPath)) { \$dir } else { \"\$oldPath;\$dir\" }
            [Environment]::SetEnvironmentVariable('Path', \$newPath, 'User')
            Write-Output 'PATH do usuário atualizado.'
        } else {
            Write-Output 'C:\\Tools\\bin já está no PATH do usuário.'
        }
    "

    log "Concluído. Feche e reabra o terminal (ou reinicie o Windows Explorer)."
}

setup_wsl_shortcut() {
    log "Configurando atalho 'code' no WSL..."

    local win_exe="/mnt/c/Program Files/OpenIDEA/openidea.exe"
    local rc_file="$HOME/.bashrc"
    [[ -n "${ZSH_VERSION:-}" ]] && rc_file="$HOME/.zshrc"

    local alias_line="alias code='\"${win_exe}\"'"
    if ! grep -Fqx "$alias_line" "$rc_file" 2>/dev/null; then
        echo "" >> "$rc_file"
        echo "# Atalho para abrir o OpenIDEA com o comando 'code'" >> "$rc_file"
        echo "$alias_line" >> "$rc_file"
        log "Alias adicionado em $rc_file"
    else
        log "Alias já existe em $rc_file"
    fi

    log "Concluído. Recarregue o shell com: source $rc_file"
}

setup_linux_shortcut() {
    log "Configurando atalho 'code' no Linux..."

    local target="/usr/local/bin/code"
    if [[ -w "$(dirname "$target")" ]]; then
        cat > "$target" <<EOF
#!/usr/bin/env bash
exec "${OPENIDEA_LINUX_PATH}" "\$@"
EOF
        chmod +x "$target"
        log "Criado: $target"
    else
        warn "Sem permissão de escrita em $(dirname "$target"). Execute o script com sudo ou crie manualmente:"
        warn "  sudo tee $target > /dev/null <<'EOF'"
        warn "  #!/usr/bin/env bash"
        warn "  exec \"${OPENIDEA_LINUX_PATH}\" \"\$@\""
        warn "  EOF"
        warn "  sudo chmod +x $target"
    fi
    log "Concluído. Teste com: code ."
}

# --- Main -------------------------------------------------------------------

main() {
    local env
    env=$(detect_env)

    case "$env" in
        windows)
            check_and_install_windows
            setup_windows_shortcut
            ;;
        wsl)
            check_and_install_wsl
            setup_wsl_shortcut
            ;;
        linux)
            check_and_install_linux
            setup_linux_shortcut
            ;;
        *)
            error "Ambiente não reconhecido. Este script suporta Git Bash/MSYS (Windows), WSL e Linux nativo."
            ;;
    esac
}

main "$@"