F="${2:-.}"
D=$(date +%F)

perguntar() {
  read -rp "$1 [s/N] " r
  [[ "$r" =~ ^[sS]$ ]]
}

case "$1" in
  ajuda|-h)
    echo "listar | hoje | organizar | repetidos | datar | guardar | limpar | arrumar"
    ;;
  listar|ls|"")
    ls -lah "$F"
    ;;
  hoje)
    mkdir -p "$D"
    cd "$D"
    ;;
  organizar)
    perguntar "organizar arquivos?" || exit
    find "$F" -maxdepth 1 -type f -print0 |
    while IFS= read -r -d '' a; do
      t="${a##*.}"
      [[ "$t" == "$a" ]] && t="outros"
      t=$(echo "$t" | tr '[:upper:]' '[:lower:]')
      mkdir -p "$F/$t"
      mv -n "$a" "$F/$t/"
    done
    echo "Pronto."
    ;;
  repetidos|duplicados)
    echo "procurando itens duplicados > $F..."
    find "$F" -type f -print0 |
    xargs -0 -r sha256sum 2>/dev/null |
    sort | awk 'p==$1 {if(!v++) print old; print} {p=$1;old=$0}'
    ;;
  datar)
    [[ -e "$F" ]] && mv "$F" "${D}_$(basename "$F")"
    ;;
  guardar)
    tar -czf "backup_$D.tar.gz" "$F"
    ;;
  limpar)
    perguntar "quer limpa os arquivos temporários e dirs vazios?" || exit
    find "$F" -type f \( -name "*.tmp" -o -name "*~" \) -delete
    ;;
  arrumar)
    find "$F" -type d -exec chmod 755 {} +
    find "$F" -type f -exec chmod 644 {} +
    echo "permissoes revisadas"
    ;;
  *)
    mkdir -p "$1"/{arquivos,documentos,imagens,backup}
    echo "pronto."
    ;;
esac
