#!/usr/bin/env bash
# Instalador local de CharPosition. Compatible con Bash 3.2 de macOS.
set -euo pipefail

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
    printf '%s\n' "Uso: $0 [install|symlink|copy|location|uninstall|help]" \
        "Sin argumentos abre el menú. install permite elegir entre enlace y copia." \
        "Para indicar otra ubicación, define WOW_RETAIL con la ruta a Interface/AddOns."
}

action=${1:-menu}
if (( $# > 1 )); then usage >&2; exit 1; fi
if [[ $action == menu ]]; then
    printf '%s\n' 'Cmarker' '1) Instalar o actualizar' '2) Desinstalar' \
        '3) Mostrar ubicación' '4) Cómo recargar el addon' '5) Salir'
    read -r -p 'Elige una opción (1-5): ' choice || exit 1
    case "$choice" in
        1) action=install ;;
        2) action=uninstall ;;
        3) action=location ;;
        4) echo 'Escribe /reload en WoW.'; exit 0 ;;
        5) exit 0 ;;
        *) fail 'Opción desconocida' ;;
    esac
fi
case "$action" in
    help|-h|--help) usage; exit 0 ;;
    install|symlink|copy|location|uninstall) ;;
    *) usage >&2; exit 1 ;;
esac

unset CDPATH
root=$(cd -P -- "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
src="$root/source"
toc="$src/Cmarker.toc"

find_addons() {
    local base path
    local -a bases
    if [[ -n ${WOW_RETAIL+x} ]]; then
        path=$WOW_RETAIL
    else
        case "$OSTYPE" in
            darwin*) bases=(/Applications "$HOME/Applications" "$HOME/Library/Application Support") ;;
            msys*|cygwin*|win32*) bases=("${PROGRAMFILES:-/c/Program Files}" "/c/Program Files (x86)") ;;
            *) bases=("$HOME/.wine/drive_c/Program Files" "$HOME/.wine/drive_c/Program Files (x86)") ;;
        esac
        for base in "${bases[@]}"; do
            for path in "$base/World of Warcraft/_retail_/Interface/"{AddOns,Addons}; do
                if [[ -d $path ]]; then break 2; fi
            done
        done
        if [[ ! -d $path ]]; then
            read -r -p 'Ruta a la carpeta AddOns de WoW Retail: ' path ||
                fail 'Indica la ruta mediante WOW_RETAIL.'
        fi
    fi
    [[ -d $path ]] || fail "No se encuentra la carpeta AddOns: $path"
    addons=$(cd -P -- "$path" && pwd -P)
    case "$addons" in
        */AddOns|*/Addons) ;;
        *) fail "Se esperaba una carpeta AddOns, se recibió $addons" ;;
    esac
    target="$addons/Cmarker"
}

validate_source() {
    [[ -d $src && ! -L $src && -f $toc && ! -L $toc ]] || fail "Revisa el origen: $src"
    version=$(awk '/^## Version:/ {sub(/\r$/, "", $3); print $3; exit}' "$toc")
    [[ $version =~ ^[0-9][a-zA-Z0-9.-]*$ ]] || fail 'Versión incorrecta en Cmarker.toc'
    local file
    files=(Cmarker.toc)
    while IFS= read -r file || [[ -n $file ]]; do
        file=${file%$'\r'}
        [[ $file =~ ^[[:space:]]*($|#) ]] && continue
        [[ $file =~ ^[a-zA-Z0-9_-]+[.](lua|xml)$ && -f $src/$file && ! -L $src/$file ]] ||
            fail "Archivo no válido o ausente en Cmarker.toc: $file"
        files+=("$file")
    done < "$toc"
    (( ${#files[@]} > 1 )) || fail 'Cmarker.toc no contiene archivos.'
}

check_target() {
    # Un enlace se sustituye o se retira sin entrar en su destino.
    if [[ -L $target || ! -e $target ]]; then return 0; fi
    [[ -d $target && -f $target/Cmarker.toc && ! -L $target/Cmarker.toc ]] ||
        fail "La carpeta existente no parece una instalación de Cmarker: $target"
    [[ ! $target -ef $src && ! -e $target/.git && $root != "$target" && $root != "$target/"* ]] ||
        fail 'La ruta de instalación contiene el código fuente.'
}

find_addons
if [[ $action == location ]]; then printf '%s\n' "$target"; exit 0; fi
check_target
if [[ $action == uninstall ]]; then
    if [[ ! -e $target && ! -L $target ]]; then echo 'Cmarker no está instalado.'; exit 0; fi
    read -r -p "¿Desinstalar $target? [s/N] " reply || exit 1
    case "$reply" in [sSyY]) ;; *) echo 'Operación cancelada.'; exit 0 ;; esac
    check_target
    if [[ -L $target ]]; then unlink "$target"; else rm -rf -- "$target"; fi
    echo 'Cmarker desinstalado.'
    exit 0
fi

validate_source
if [[ $action == install ]]; then
    read -r -p '¿Usar un enlace de desarrollo (s) o copiar los archivos (n)? ' reply || exit 1
    case "$reply" in
        [sSyY]) action=symlink ;;
        [nN]) action=copy ;;
        *) fail 'Instalación cancelada.' ;;
    esac
fi

# Preparar primero en el mismo volumen para poder restaurar la instalación anterior.
stage=$(mktemp -d "$addons/.Cmarker.XXXXXXXX")
done_installing=no
cleanup() {
    if [[ $done_installing != yes && ( -e $stage/old || -L $stage/old ) ]]; then
        if [[ -e $target || -L $target ]] || ! mv "$stage/old" "$target"; then
            printf 'Instalación anterior conservada en %s/old\n' "$stage" >&2
            return
        fi
    fi
    rm -rf -- "$stage"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
if [[ $action == symlink ]]; then
    ln -s "$src" "$stage/new"
else
    mkdir "$stage/new"
    for file in "${files[@]}"; do cp "$src/$file" "$stage/new/"; done
fi
check_target
if [[ -e $target || -L $target ]]; then mv "$target" "$stage/old"; fi
mv "$stage/new" "$target"
done_installing=yes
printf 'Cmarker %s instalado en %s (%s).\n' "$version" "$target" "$action"
echo 'Usa /reload en WoW.'
