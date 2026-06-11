#!/bin/zsh
# vectorize.sh — converte imagens (png, jpg, ...) e PDFs em SVG.
#
# Uso:
#   vectorize.sh arquivo1.png arquivo2.pdf ...   → gera .svg ao lado de cada arquivo
#   vectorize.sh --capture                        → seleciona uma região da tela e vetoriza
#
# Ferramentas: vtracer (traçado vetorial colorido) + poppler (PDFs). Tudo open-source.

set -u

VTRACER="$HOME/.local/bin/vtracer"
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

notify() {
  /usr/bin/osascript -e "display notification \"$2\" with title \"$1\"" >/dev/null 2>&1
}

# Devolve um caminho que não existe ainda (acrescenta -1, -2, ... se preciso)
unique_path() {
  local p="$1"
  if [[ ! -e "$p" ]]; then print -r -- "$p"; return; fi
  local dir="${p:h}" base="${${p:t}%.*}" ext="${p:e}" n=1
  while [[ -e "$dir/$base-$n.$ext" ]]; do (( n++ )); done
  print -r -- "$dir/$base-$n.$ext"
}

# trace_image <entrada> <saida.svg> — vetoriza um bitmap com vtracer
trace_image() {
  local in="$1" out="$2" tmp="" rc
  case "${in:l}" in
    *.png|*.jpg|*.jpeg|*.bmp|*.gif|*.webp) ;;
    *) # formatos como HEIC/TIFF: converte antes para PNG com sips
      tmp="$(mktemp -t vectorize).png"
      sips -s format png "$in" --out "$tmp" >/dev/null 2>&1 || { rm -f "$tmp"; return 1; }
      in="$tmp" ;;
  esac
  "$VTRACER" --input "$in" --output "$out" >/dev/null 2>&1
  rc=$?
  [[ -n "$tmp" ]] && rm -f "$tmp"
  [[ $rc -eq 0 && -s "$out" ]]
}

# vectorize_pdf <entrada.pdf> — PDF vetorial vira SVG direto (pdftocairo);
# PDF escaneado (sem fontes) é rasterizado a 300dpi e traçado com vtracer.
vectorize_pdf() {
  local in="$1" dir="${1:h}" base="${${1:t}%.*}"
  local pages nfonts p out ok=0
  pages=$(pdfinfo "$in" 2>/dev/null | awk '/^Pages:/{print $2}')
  [[ -z "$pages" ]] && return 1
  nfonts=$(pdffonts "$in" 2>/dev/null | tail -n +3 | grep -c . || true)

  if (( nfonts == 0 )); then
    # Provavelmente escaneado → rasteriza e traça
    local tmpd img i=0
    tmpd=$(mktemp -d -t vectorize_pdf)
    pdftoppm -r 300 -png "$in" "$tmpd/page" 2>/dev/null || { rm -rf "$tmpd"; return 1; }
    for img in "$tmpd"/page*.png(N); do
      (( i++ ))
      if (( pages > 1 )); then out="$dir/$base-p$i.svg"; else out="$dir/$base.svg"; fi
      out=$(unique_path "$out")
      trace_image "$img" "$out" && { (( ok++ )); LAST_OUT="$out"; }
    done
    rm -rf "$tmpd"
  else
    # PDF com conteúdo vetorial → conversão direta, preserva os vetores originais
    for p in {1..$pages}; do
      if (( pages > 1 )); then out="$dir/$base-p$p.svg"; else out="$dir/$base.svg"; fi
      out=$(unique_path "$out")
      pdftocairo -svg -f $p -l $p "$in" "$out" 2>/dev/null && [[ -s "$out" ]] && { (( ok++ )); LAST_OUT="$out"; }
    done
  fi
  (( ok > 0 ))
}

do_capture() {
  local tmp out
  tmp="$(mktemp -t vectorize_cap).png"
  # Seleção interativa: arraste para marcar a região (ou barra de espaço p/ janela inteira)
  /usr/sbin/screencapture -i -t png "$tmp" 2>/dev/null
  if [[ ! -s "$tmp" ]]; then rm -f "$tmp"; exit 0; fi  # usuário cancelou (Esc)
  out=$(unique_path "$HOME/Desktop/captura-vetorizada-$(date +%Y%m%d-%H%M%S).svg")
  if trace_image "$tmp" "$out"; then
    notify "Vetorizado ✓" "${out:t} salvo na Mesa"
    open -R "$out"
  else
    notify "Falha ao vetorizar" "Não foi possível traçar a captura"
  fi
  rm -f "$tmp"
}

# ---------------- main ----------------

if [[ "${1:-}" == "--capture" ]]; then
  do_capture
  exit 0
fi

if (( $# == 0 )); then
  echo "Uso: vectorize.sh <arquivos...> | --capture" >&2
  exit 1
fi

ok=0 fail=0 LAST_OUT=""
for f in "$@"; do
  case "${f:l}" in
    *.pdf)
      if vectorize_pdf "$f"; then (( ok++ )); else (( fail++ )); fi ;;
    *)
      out=$(unique_path "${f%.*}.svg")
      if trace_image "$f" "$out"; then (( ok++ )); LAST_OUT="$out"; else (( fail++ )); fi ;;
  esac
done

if (( fail == 0 )); then
  notify "Vetorizado ✓" "$ok arquivo(s) convertido(s) para SVG"
else
  notify "Vetorização concluída" "$ok ok, $fail falha(s)"
fi
(( ok == 1 )) && [[ -n "$LAST_OUT" ]] && open -R "$LAST_OUT"
exit $(( fail > 0 ))
