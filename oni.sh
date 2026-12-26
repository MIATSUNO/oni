eu="$(readlink -f "$0")"
cmd="${1:-listar}"
pasta="${2:-.}"
hoje=$(date +%F)

perguntar() { read -rp "$1 [s/N] " r; [[ "$r" == [sSyY] ]]; }
entrar() { echo "ENTRAR:$(realpath "$1")"; }l
if [[ "$cmd" == "--instalar" ]]; then
    rc="$HOME/.bashrc"
    [[ "$SHELL" == *zsh ]] && rc="$HOME/.zshrc"
    if ! grep -q '^oni()' "$rc" 2>/dev/null; then
        cat >> "$rc" <<FIM

oni() {
    local saida destino
    saida="\$(bash "$eu" "\$@")"
    printf '%s\n' "\$saida" | sed '/^ENTRAR:/d'
    destino="\$(printf '%s\n' "\$saida" | sed -n 's/^ENTRAR://p' | tail -1)"
    [[ -d "\$destino" ]] && cd "\$destino"
}
FIM
    fi
    echo "pronto. usa o source $rc"
    exit
fi

case "$cmd" in
    ajuda|-h|--help) echo "listar | hoje | organizar | repetidos | datar | guardar | limpar | arrumar | entrar" ;;
    listar|ls)
        shopt -s dotglob nullglob
        n=0
        agora=$(date +%s)
        for item in "$pasta"/*; do
            n=$((n + 1))
            idade=$((agora - $(stat -c %Y "$item" 2>/dev/null || echo 0)))
            printf '%02d. ' "$n"
            (( idade >= 0 && idade < 86400 )) && printf '\033[30;103m'
            [[ -d "$item" ]] && printf '\033[1;34m'
            printf '%s\033[0m\n' "$(basename -- "$item")"
        done ;;
    hoje) mkdir -p "$hoje"; entrar "$hoje" ;;
    organizar)
        perguntar "organizar arquivos em $pasta?" || exit
        find "$pasta" -maxdepth 1 -type f -print0 | while IFS= read -r -d '' arq; do
            nome="$(basename -- "$arq")"
            tipo="${nome##*.}"
            [[ "$tipo" == "$nome" || -z "$tipo" ]] && tipo=outros
            tipo="${tipo,,}"
            mkdir -p "$pasta/$tipo"
            mv -n -- "$arq" "$pasta/$tipo/"
        done
        echo "organização finalizada."
        entrar "$pasta" ;;
    repetidos|duplicados)
        echo "vendo duplicados: $pasta"
        find "$pasta" -type f -print0 | xargs -0 -r sha256sum 2>/dev/null | sort | uniq -w64 -D ;;
    datar) [[ -e "$pasta" ]] && mv -- "$pasta" "$(dirname -- "$pasta")/${hoje}_$(basename -- "$pasta")" ;;
    guardar)
        backup="backup_$(date +%F_%H-%M-%S).tar.gz"
        tar --warning=no-file-changed --exclude="$backup" -czf "$backup" "$pasta" ;;
    limpar)
        perguntar "apagar itens temporários e as pastas que tão vazias?" || exit
        find "$pasta" -type f \( -name '*.tmp' -o -name '*~' -o -name '.DS_Store' \) -delete
        find "$pasta" -mindepth 1 -type d -empty -delete ;;
    arrumar)
        find "$pasta" -type d -exec chmod 755 {} +
        find "$pasta" -type f -name '*.sh' -exec chmod +x {} +
        echo "permissoes revisadas." ;;
    entrar|ir) entrar "$pasta" ;;
    *)
        mkdir -p -- "$cmd"/{arquivos,documentos,imagens,backup}
        printf '# %s\ncriado em %s\n' "$cmd" "$hoje" > "$cmd/LEIA-ME.md"
        echo "pronto."
        entrar "$cmd" ;;
esac
