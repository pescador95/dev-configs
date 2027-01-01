# dev-configs

Configurações pessoais de ambiente de desenvolvimento: keybindings, extensões e scripts de setup para as IDEs que utilizo no dia a dia (VS Code, IntelliJ IDEA, OpenIDEA) e para a extensão Continue.

## Estrutura do repositório

```
.
├── .continue/              # Configurações da extensão Continue (regras, MCP servers)
├── intellij-openidea/      # Keybindings para IntelliJ IDEA e OpenIDEA
├── vscode/                 # Keybindings e configurações do VS Code
├── setup-code-openidea.sh  # Script que configura o comando `code` para abrir o OpenIDEA
└── .gitattributes          # Normalização de finais de linha (LF para .sh)
```

## VS Code

### Keybindings

Copie o arquivo `vscode/keybindings.json` para o diretório de configurações do VS Code:

| Sistema | Caminho |
| :--- | :--- |
| **Windows** | `%APPDATA%\Code\User` |
| **Linux** | `~/.config/Code/User` |

### Continue (extensão)

Para a extensão [Continue](https://continue.dev/), copie todo o conteúdo do diretório `.continue` deste repositório para:

| Sistema | Caminho |
| :--- | :--- |
| **Windows** | `%USERPROFILE%\.continue` |
| **Linux** | `~/.continue/` |

- **Extensão:** [Continue – VS Code Marketplace](https://marketplace.visualstudio.com/items?itemName=Continue.continue)
- **Site:** [continue.dev](https://continue.dev/)

#### MCP (Model Context Protocol)

Após copiar o diretório `.continue`, gere a configuração de MCP para o seu sistema operacional:

```bash
cd ~/.continue/mcpServers
./create-mcp.sh
```

> No Windows, execute o script usando o **Git Bash**.

O script gera a configuração de MCP adequada ao sistema operacional atual. A pasta `sources` é o **diretório raiz que contém os projetos de código** aos quais o servidor de filesystem do MCP pode acessar. Ela deve estar localizada no diretório home do usuário (por exemplo, `/home/<user>/sources` no Linux).

**Exemplo (Linux):**

```yaml
name: Local Config
version: 0.0.1
schema: v1

mcpServers:
  - name: filesystem-server-linux
    command: npx
    args:
      - -c
      - exec npx -y @modelcontextprotocol/server-filesystem "/home/<user>/sources"
    env: {}
```

**Exemplo (Windows):**

```yaml
name: Local Config
version: 0.0.1
schema: v1

mcpServers:
  - name: filesystem-server-windows
    command: npx
    args:
      - -y
      - "@modelcontextprotocol/server-filesystem"
      - "C:\\sources"
    env: {}
```

## IntelliJ IDEA / OpenIDEA

Os keybindings para IntelliJ IDEA e OpenIDEA estão no diretório `intellij-openidea/`. Consulte os arquivos e a documentação da IDE para importá-los (geralmente via **File > Manage IDE Settings > Import Settings** ou pelo diretório de configurações da IDE).

## Script de setup: comando `code` apontando para o OpenIDEA

O script `setup-code-openidea.sh` automatiza a configuração do comando `code` para abrir o OpenIDEA, tanto no **Windows (Git Bash)** quanto no **WSL** e no **Linux nativo**.

### O que o script faz

1. Detecta o ambiente atual (`windows`, `wsl` ou `linux`).
2. Verifica se o OpenIDEA já está instalado. Se não estiver, baixa e instala a versão mais recente automaticamente.
3. Configura o atalho `code` para chamar o OpenIDEA:
   - **Windows:** cria `C:\Tools\bin\code.cmd` e adiciona essa pasta ao `PATH` do usuário.
   - **WSL:** adiciona um alias no `~/.bashrc` (ou `~/.zshrc`).
   - **Linux nativo:** cria `/usr/local/bin/code`.

### Como usar

```bash
chmod +x setup-code-openidea.sh
./setup-code-openidea.sh
```

> **Windows:** execute pelo **Git Bash**.  
> **Linux:** se necessário, execute com `sudo` para permitir a escrita em `/usr/local/bin`.

Após a execução, **feche e reabra o terminal** (ou reinicie o Windows Explorer no Windows) para que o novo `PATH` tenha efeito. Em seguida, teste com:

```bash
code .
```

O OpenIDEA deve abrir com o diretório atual como projeto.

## Notas

- O arquivo `.gitattributes` força finais de linha **LF** para arquivos `.sh`, evitando o erro `bash\r: No such file or directory` ao executar scripts no WSL ou Linux.
- Este repositório centraliza configurações de múltiplas IDEs. Sinta-se à vontade para adaptar os caminhos e nomes conforme o seu ambiente.
