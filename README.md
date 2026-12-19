# Gemini for Linux (Wine embutido)

Empacotamento do aplicativo desktop oficial do **Google Gemini para Windows (`v1.29.2`)** com **Wine `11.23` (`amd64-wow64`) embutido**, pronto para rodar no Linux em formato **`.AppImage`** e **`.deb`** — sem precisar instalar o Wine no sistema.

> **Nota sobre o `GeminiSetup.exe`:** o arquivo `GeminiSetup.exe` (~12,6 MB) é um instalador online (*Omaha4 / Google Update stub*). A partir do `appguid` contido nele (`{533DD80C-942A-4464-B6A9-2E59428D784E}`), foi obtido o pacote completo oficial `GeminiSetup-1.29.2_uncompressed.exe` (Electron `45.8.1`, `arch=x64`), extraído e empacotado junto com o Wine portátil.

## Downloads

Baixe os pacotes prontos na aba [Releases](../../releases):

- **`Gemini-Linux-1.29.2-x86_64.AppImage`** — portátil, não precisa instalar.
- **`gemini-linux_1.29.2_amd64.deb`** — instalação nativa para Debian / Ubuntu / Linux Mint / Pop!_OS.

## Como usar

### AppImage

```bash
chmod +x Gemini-Linux-1.29.2-x86_64.AppImage
./Gemini-Linux-1.29.2-x86_64.AppImage
```

> Em sistemas sem FUSE 2, você pode rodar com:
> ```bash
> ./Gemini-Linux-1.29.2-x86_64.AppImage --appimage-extract-and-run
> ```

### Pacote `.deb`

```bash
sudo apt install ./gemini-linux_1.29.2_amd64.deb
gemini-linux
```

O atalho **Gemini** também será adicionado ao menu de aplicativos.

## Opções e solução de problemas

O launcher cria automaticamente um prefixo Wine gravável em `~/.local/share/gemini-linux/wineprefix` na primeira execução e inicia o `Gemini.exe` com `--no-sandbox --disable-gpu-sandbox` (flags recomendadas para apps Electron/Chromium no Wine).

| Comando / Variável | Descrição |
| --- | --- |
| `gemini-linux --gemini-linux-version` | Exibe as versões do wrapper, Gemini e Wine embutido |
| `gemini-linux --reset-prefix` | Recria o prefixo Wine do usuário |
| `GEMINI_DISABLE_GPU=1 gemini-linux` | Passa `--disable-gpu` caso a janela fique preta ou ocorram erros gráficos |
| `GEMINI_DEBUG=1 gemini-linux` | Ativa logs de depuração do Wine |
| `GEMINI_WINEPREFIX=/caminho` | Define um prefixo Wine personalizado |

## Como recompilar

```bash
./scripts/build.sh
```

O script baixa o pacote completo do Gemini, o Wine portátil (`amd64-wow64`) e o `appimagetool`, e gera os artefatos em `dist/`.
