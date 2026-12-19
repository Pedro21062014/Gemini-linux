<p align="center">
  <img src="assets/gemini.png" alt="Gemini Logo" width="112" />
</p>

<h1 align="center">Gemini for Linux (Wine embutido)</h1>

<p align="center">
  Aplicativo desktop oficial do <strong>Google Gemini para Windows (v1.29.2)</strong> empacotado com <strong>Wine 11.23 (amd64-wow64) embutido</strong>, pronto para rodar no Linux em <code>.AppImage</code> e <code>.deb</code> — sem precisar instalar o Wine no sistema.
</p>

<p align="center">
  <a href="https://github.com/Pedro21062014/Gemini-linux/releases"><img alt="Release" src="https://img.shields.io/github/v/release/Pedro21062014/Gemini-linux?color=1a73e8&style=flat-square" /></a>
  <img alt="Gemini" src="https://img.shields.io/badge/Gemini-1.29.2-4285F4?style=flat-square" />
  <img alt="Wine" src="https://img.shields.io/badge/Wine-11.23%20wow64-722F37?style=flat-square" />
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Linux%20x86__64-24292F?style=flat-square" />
  <img alt="Formats" src="https://img.shields.io/badge/Formats-AppImage%20%7C%20.deb-2ea44f?style=flat-square" />
</p>

---

## Screenshots

### Tela inicial do Gemini (`1.29.2`) rodando no Linux via Wine `11.23`

<p align="center">
  <img src="assets/screenshots/gemini-welcome.png" alt="Gemini Desktop rodando no Linux via Wine" width="880" />
</p>

### Captura completa da sessão X11 (`Xvfb` + `Openbox` + Wine `11.23`)

Mostrando o ícone do Gemini na bandeja do sistema (*tray*) e a janela principal renderizada corretamente via Wine com `--disable-gpu`:

<p align="center">
  <img src="assets/screenshots/gemini-wine-linux-desktop.png" alt="Captura completa do Gemini rodando com Wine no Linux" width="880" />
</p>

---

## Downloads

Baixe os pacotes prontos na aba [Releases](../../releases):

| Formato | Arquivo | Tamanho aprox. | Indicação |
| --- | --- | --- | --- |
| **AppImage** | `Gemini-Linux-1.29.2-x86_64.AppImage` | ~320 MB | Portátil, funciona na maioria das distros Linux x86_64 |
| **Debian / Ubuntu** | `gemini-linux_1.29.2_amd64.deb` | ~214 MB | Instalação nativa em Debian, Ubuntu, Linux Mint, Pop!_OS |

---

## Como usar

### Opção 1: AppImage

```bash
chmod +x Gemini-Linux-1.29.2-x86_64.AppImage
./Gemini-Linux-1.29.2-x86_64.AppImage
```

> Em sistemas sem FUSE 2, execute com:
> ```bash
> ./Gemini-Linux-1.29.2-x86_64.AppImage --appimage-extract-and-run
> ```

### Opção 2: Pacote `.deb`

```bash
sudo apt install ./gemini-linux_1.29.2_amd64.deb
gemini-linux
```

O atalho **Gemini** também será adicionado ao menu de aplicativos.

---

## Como funciona

1. **Origem do app:** o `GeminiSetup.exe` (~12,6 MB) é um instalador online (*Omaha4 / Google Update stub*). A partir do `appguid` contido nele (`{533DD80C-942A-4464-B6A9-2E59428D784E}`), o script obtém o pacote completo oficial `GeminiSetup-1.29.2_uncompressed.exe` (Electron `45.8.1`, `x64`) e extrai o diretório principal do aplicativo (`app-1.29.2/`).
2. **Wine portátil embutido:** o runtime **Wine 11.23 (`amd64-wow64`)** é incluído dentro do pacote (sem headers/ferramentas de compilação para reduzir tamanho e sem depender de bibliotecas 32-bit `i386` no sistema).
3. **Execução limpa:** na primeira abertura, o launcher cria automaticamente um prefixo Wine gravável em `~/.local/share/gemini-linux/wineprefix`.
   - **`--disable-gpu` vem ativado por padrão** para evitar tela branca com WineD3D (testado em sessão real `Xvfb` + `Openbox`).
   - **Não usa `--no-sandbox`**, pois o próprio `Gemini.exe` bloqueia a execução se essa flag for passada.

---

## Opções e solução de problemas

| Comando / Variável | Descrição |
| --- | --- |
| `gemini-linux --gemini-linux-version` | Exibe as versões do wrapper, Gemini e Wine embutido |
| `gemini-linux --reset-prefix` | Recria o prefixo Wine do usuário (`~/.local/share/gemini-linux/wineprefix`) |
| `GEMINI_ENABLE_GPU=1 gemini-linux` | Remove o `--disable-gpu` padrão para testar aceleração de hardware (experimental) |
| `GEMINI_DEBUG=1 gemini-linux` | Ativa logs de depuração do Wine (`+err,+warn`) |
| `GEMINI_WINEPREFIX=/caminho` | Define um diretório personalizado para o prefixo Wine |

---

## Como recompilar

```bash
./scripts/build.sh
```

Requisitos: `curl`, `python3`, `7z` (`p7zip-full`), `tar`, `mksquashfs` (`squashfs-tools`) e `dpkg-deb`.
Os pacotes finais serão gerados em `dist/`.
