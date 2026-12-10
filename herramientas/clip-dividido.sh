#!/usr/bin/env bash
# clip-dividido.sh — pantalla dividida vertical 1080x1920: clip arriba, gameplay abajo.
#
# Uso:
#   herramientas/clip-dividido.sh CLIP.mp4 GAMEPLAY.mp4 SALIDA.mp4 [INICIO] [DURACION] [SUBS.srt]
#
#   CLIP      el clip (16:9) que va ARRIBA; de aquí sale el audio
#   GAMEPLAY  vídeo que va ABAJO (sin audio; se repite en bucle si es más corto que el clip)
#   INICIO    segundo del clip donde empezar (por defecto 0)
#   DURACION  segundos a cortar (por defecto 30; los Shorts admiten hasta 60)
#   SUBS.srt  opcional: subtítulos grandes en la costura entre los dos vídeos
#
# Variables opcionales:
#   X_CLIP    dónde centrar el recorte horizontal del clip, 0 (izquierda) a 1 (derecha). Por defecto 0.5
#   X_GAME    lo mismo para el gameplay. Por defecto 0.5
#
# OJO (decisión de Aitor, 2026-12-10): el clip arriba es de otra persona. Sin su permiso por escrito
# Content ID puede reclamarlo (los ingresos van al dueño) y YouTube puede negar la monetización por
# contenido reutilizado. El gameplay de abajo tiene que ser TUYO (o libre de derechos).
# Recomendado: usar un canal aparte de este canal de GTA 6.
set -euo pipefail

clip="${1:?falta CLIP.mp4}"; game="${2:?falta GAMEPLAY.mp4}"; out="${3:?falta SALIDA.mp4}"
ini="${4:-0}"; dur="${5:-30}"; subs="${6:-}"
xc="${X_CLIP:-0.5}"; xg="${X_GAME:-0.5}"
[ -f "$clip" ] || { echo "No existe $clip" >&2; exit 1; }
[ -f "$game" ] || { echo "No existe $game" >&2; exit 1; }

# Cada mitad mide 1080x960. Se amplía hasta cubrirla y se recorta según X_*.
mitad() {  # $1 = etiqueta de entrada, $2 = x (0..1), $3 = etiqueta de salida
  echo "[$1]scale=1080:960:force_original_aspect_ratio=increase,crop=1080:960:'(iw-1080)*$2':'(ih-960)/2',setsar=1[$3]"
}

fc="$(mitad 0:v "$xc" arriba);$(mitad 1:v "$xg" abajo);[arriba][abajo]vstack=inputs=2[v]"
mapa="[v]"
if [ -n "$subs" ]; then
  [ -f "$subs" ] || { echo "No existe $subs" >&2; exit 1; }
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  cp "$subs" "$tmp/subs.srt"
  # Alignment=10 (código SSA) = centro de la pantalla = la costura entre los dos vídeos
  fc="$fc;[v]subtitles=$tmp/subs.srt:force_style='FontName=DejaVu Sans,Bold=1,FontSize=14,PrimaryColour=&H0000FFFF,OutlineColour=&H00000000,Outline=3,Alignment=10'[vs]"
  mapa="[vs]"
fi

ffmpeg -hide_banner -loglevel error -y \
  -ss "$ini" -t "$dur" -i "$clip" \
  -stream_loop -1 -i "$game" \
  -filter_complex "$fc" -map "$mapa" -map 0:a? \
  -t "$dur" -r 30 -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p \
  -c:a aac -b:a 160k -movflags +faststart "$out"

echo "Listo: $out ($(ffprobe -v error -show_entries stream=width,height -of csv=p=0 "$out" | head -1))"
