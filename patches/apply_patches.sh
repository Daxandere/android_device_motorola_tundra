#!/usr/bin/env bash
set -euo pipefail

export LC_ALL=C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=0
TOP_DIR=""

usage() {
    cat <<EOF
Uso: $(basename "$0") [OPCIONES] [RUTA_RAIZ_AOSP]

Opciones:
  --check, --dry-run   Verifica si los parches aplican sin modificar los repos
  -h, --help           Muestra esta ayuda
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --check|--dry-run)
            DRY_RUN=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            echo "[ERROR] Opción desconocida: $1" >&2
            usage >&2
            exit 1
            ;;
        *)
            if [ -n "$TOP_DIR" ]; then
                echo "[ERROR] Argumento inesperado: $1" >&2
                usage >&2
                exit 1
            fi
            TOP_DIR="$1"
            ;;
    esac
    shift
done

if [ -z "$TOP_DIR" ]; then
    TOP_DIR="$SCRIPT_DIR/../../../.."
fi

if [ ! -d "$TOP_DIR" ]; then
    echo "[ERROR] No existe el directorio raíz AOSP: $TOP_DIR" >&2
    exit 1
fi
TOP_DIR="$(cd "$TOP_DIR" && pwd)"

if [ ! -f "$TOP_DIR/build/envsetup.sh" ] && [ ! -d "$TOP_DIR/.repo" ]; then
    echo "[ERROR] '$TOP_DIR' no parece la raíz de un árbol AOSP (falta build/envsetup.sh y .repo)" >&2
    exit 1
fi

map_project_dir() {
    case "$1" in
        frameworks_base)
            echo "frameworks/base"
            ;;
        *)
            return 1
            ;;
    esac
}

applied=0
skipped=0
checked=0
conflicts=0

shopt -s nullglob
for subdir in "$SCRIPT_DIR"/*/; do
    subdir="${subdir%/}"
    subdir_name="$(basename "$subdir")"

    if ! rel_target="$(map_project_dir "$subdir_name")"; then
        echo "[ERROR] Subdirectorio de parches sin mapeo definido: $subdir_name" >&2
        exit 1
    fi

    target="$TOP_DIR/$rel_target"
    patches=("$subdir"/*.patch)
    if [ "${#patches[@]}" -eq 0 ]; then
        continue
    fi

    if [ ! -d "$target" ] || [ ! -e "$target/.git" ]; then
        echo "[ERROR] El repositorio destino no existe o no tiene .git: $target" >&2
        exit 1
    fi

    rebase_apply_dir="$(git -C "$target" rev-parse --git-path rebase-apply)"
    case "$rebase_apply_dir" in
        /*) ;;
        *) rebase_apply_dir="$target/$rebase_apply_dir" ;;
    esac
    if [ -e "$rebase_apply_dir" ]; then
        echo "[ERROR] Hay un rebase/am en curso ($rebase_apply_dir) en $rel_target" >&2
        exit 1
    fi

    for patch in "${patches[@]}"; do
        patch_name="$(basename "$patch")"
        rel_patch="$subdir_name/$patch_name"

        if git -C "$target" apply --reverse --check "$patch" >/dev/null 2>&1; then
            echo "[SKIP] $rel_patch (ya aplicado en $rel_target)"
            skipped=$((skipped + 1))
            continue
        fi

        if [ "$DRY_RUN" -eq 1 ]; then
            if git -C "$target" apply --check "$patch" >/dev/null 2>&1; then
                echo "[OK-CHECK] $rel_patch -> $rel_target"
                checked=$((checked + 1))
            else
                echo "[CONFLICT] $rel_patch -> $rel_target" >&2
                conflicts=$((conflicts + 1))
            fi
        else
            if git -C "$target" am --3way "$patch"; then
                echo "[APPLIED] $rel_patch -> $rel_target"
                applied=$((applied + 1))
            else
                git -C "$target" am --abort >/dev/null 2>&1 || true
                echo "[ERROR] Falló al aplicar $rel_patch en $rel_target" >&2
                exit 1
            fi
        fi
    done
done
shopt -u nullglob

if [ "$DRY_RUN" -eq 1 ]; then
    echo "Resumen (--check): ok=$checked, omitidos=$skipped, conflictos=$conflicts"
    if [ "$conflicts" -gt 0 ]; then
        exit 1
    fi
else
    echo "Resumen: aplicados=$applied, omitidos=$skipped"
fi
