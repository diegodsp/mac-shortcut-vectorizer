# mac-shortcut-vectorizer

Vetoriza imagens (PNG, JPG, HEIC, WebP…) e PDFs para **SVG** com um clique, usando
apenas ferramentas open-source:

- [vtracer](https://github.com/visioncortex/vtracer) — traçado vetorial colorido de bitmaps (instalado em `~/.local/bin/vtracer`)
- [Poppler](https://poppler.freedesktop.org/) (`pdftocairo`, `pdftoppm`, `pdfinfo`, `pdffonts`) — via Homebrew

## Como usar

### 1. Botão direito no Finder (um clique)
Selecione uma ou mais imagens/PDFs no Finder → botão direito →
**Ações Rápidas → Vetorizar para SVG**. O `.svg` é criado ao lado de cada arquivo
(nunca sobrescreve: gera `nome-1.svg`, `nome-2.svg`…). Uma notificação avisa quando termina.

Dica: em *Finder → Ajustes da barra de ferramentas* dá para fixar Ações Rápidas na barra.

### 2. Capturar e marcar uma região da tela
Menu da aplicação → **Serviços → Vetorizar Captura de Tela** (ou via atalho de teclado, abaixo).
O cursor vira uma mira: **arraste para circular/assinalar a área** que quer vetorizar
(ou aperte espaço para capturar uma janela inteira; Esc cancela).
O SVG é salvo na **Mesa** como `captura-vetorizada-DATA.svg` e revelado no Finder.

Para dar um atalho de teclado: *Ajustes do Sistema → Teclado → Atalhos de Teclado →
Serviços → Geral → Vetorizar Captura de Tela* (sugestão: ⌃⇧⌘V).

> Na primeira captura o macOS pode pedir permissão de **Gravação de Tela** para o
> processo que executa o serviço — autorize uma vez e pronto.

### 3. Linha de comando
```sh
./vectorize.sh foto.png documento.pdf   # gera .svg ao lado
./vectorize.sh --capture                # seleção de região da tela
```

## Como funciona com PDFs
- **PDF vetorial** (tem texto/fontes): converte direto com `pdftocairo -svg`,
  preservando os vetores originais — qualidade perfeita.
- **PDF escaneado** (sem fontes): rasteriza a 300 dpi e traça com vtracer.
- Multipágina: gera `nome-p1.svg`, `nome-p2.svg`…

## Instalação / reinstalação
```sh
./install.sh
```
Gera as duas Quick Actions em `~/Library/Services` apontando para o `vectorize.sh`
deste diretório (não mova a pasta; se mover, rode `./install.sh` de novo).

## Ajustar a qualidade do traçado
Edite a chamada do vtracer em `vectorize.sh` (função `trace_image`). Opções úteis:
- `--colormode bw` — traçado preto e branco (logos, assinaturas)
- `--filter_speckle 8` — remove ruído/pontinhos maiores
- `--color_precision 8` — mais fidelidade de cores (arquivos maiores)
- `--mode polygon` — linhas retas em vez de curvas
