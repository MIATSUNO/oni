SELF="${BASH_SOURCE[0]:-$0}"
[[ -f "$SELF" && ! -x "$SELF" ]] && chmod +x "$SELF"

if [[ "${1:-}" == "--instalar" ]]; then
  RC="$HOME/.bashrc"; [[ -n "${ZSH_VERSION:-}" ]] && RC="$HOME/.zshrc"
  grep -q "^oni()" "$RC" 2>/dev/null || cat >> "$RC" <<EOF
oni() {
  local saida; saida="\$(bash "$(realpath "$SELF")" "\$@")"; echo "\$saida" | grep -v '^ENTRAR:'
  local pasta; pasta="\$(echo "\$saida" | sed -n 's/^ENTRAR://p' | tail -1)"
  [[ -n "\$pasta" && -d "\$pasta" ]] && cd "\$pasta"
}
EOF
  echo "ja foi! agora roda o: source $RC"; exit 0 #se tiver dado ceto
fi

FORCAR=0; ENTRAR=1; PALAVRAS=()
for p in "$@"; do case "$p" in
  -force|--forcar|-f) FORCAR=1 ;;
  -cd|--entrar) ENTRAR=1 ;;
  --nao-entrar) ENTRAR=0 ;;
  *) PALAVRAS+=("$p") ;;
esac; done

COMANDO="${PALAVRAS[0]:-listar}"
ALVO="${PALAVRAS[1]:-.}"
HOJE="$(date +%F)"; AGORA="$(date +%F_%H-%M)"

perguntar(){ [[ $FORCAR -eq 1 ]] && return 0; read -rp "$1 [s/N] " r; [[ "$r" =~ ^[sSyY]$ ]]; }
entrar(){ [[ $ENTRAR -eq 1 ]] && echo "ENTRAR:$1"; }

case "$COMANDO" in
  ajuda|help|-h|--help)
    echo "oni nome-da-pasta        cria uma pasta pronta e entra nela assim que acaba de criar como pedido"
    echo "oni hoje                 cria um dir com data de hoje e entra nele"
    echo "oni                      lista tudo aqui, numerado"
    echo "oni organizar            separa os arquivos por tipo"
    echo "oni datar arquivo.txt    coloca a data no nome"
    echo "oni guardar              faz backup da pasta atual"
    echo "oni limpar               apaga os dirs vazios e temporários"
    echo "oni repetidos            acha arquivos duplicados pra voce"
    echo "oni arrumar              corrige permissões dos arquviso"
    echo ""
    echo "use -force pro sistema não perguntar nada. assim: oni organizar -force"
    ;;

  listar|lista|ls)
    echo "Aqui em: $(pwd)"
    ls -1A "$ALVO" | nl -w2 -s'. ' 
    ;;

  hoje)
    PASTA="$HOJE"; [[ "$ALVO" != "." ]] && PASTA="$ALVO/$HOJE"
    mkdir -p "$PASTA"; echo "pasta de hoje feita $PASTA"; entrar "$PASTA"
    ;;

  organizar|organiza)
    perguntar "separar os arquivos de '$ALVO' por tipo?" || exit 0
    find "$ALVO" -maxdepth 1 -type f | while read -r arquivo; do
      tipo="${arquivo##*.}"; [[ "$tipo" == "$arquivo" ]] && tipo="outros"
      tipo="$(echo "$tipo" | tr '[:upper:]' '[:lower:]')"
      mkdir -p "$ALVO/$tipo"; mv -n "$arquivo" "$ALVO/$tipo/"
    done
    echo "Pronto."; entrar "$ALVO"
    ;;

  datar|data)
    [[ -e "$ALVO" ]] || { echo "Não achei: $ALVO"; exit 1; }
    NOVO="$(dirname "$ALVO")/${HOJE}_$(basename "$ALVO")"
    mv -v "$ALVO" "$NOVO"
    ;;

  guardar|backup)
    NOME="$(basename "$(realpath "$ALVO")")_$AGORA.tar.gz"
    tar -czf "$NOME" "$ALVO" && echo "Backup guardado: $NOME"
    ;;

  limpar|limpa)
    perguntar "Apagar pastas vazias e dirs temporários '$ALVO'?" || exit 0
    find "$ALVO" \( -name ".DS_Store" -o -name "*.tmp" -o -name "*~" \) -delete
    find "$ALVO" -type d -empty -delete 2>/dev/null
    echo "acabei."
    ;;

  repetidos|duplicados)
    echo "buscando repetidos > $ALVO..."
    find "$ALVO" -type f -exec md5sum {} + 2>/dev/null | sort | uniq -w32 -d --all-repeated=separate || echo "Nenhum repetido."
    ;;

  arrumar|permissoes)
    find "$ALVO" -type d -exec chmod 755 {} +
    find "$ALVO" -type f -exec chmod 644 {} +
    find "$ALVO" -name "*.sh" -exec chmod +x {} +
    echo "permissões reparadas."
    ;;

  entrar|ir)
    echo "Entrando em $COMANDO"; entrar "$COMANDO"
    ;;

  *)
    NOME="$COMANDO"
    if [[ -d "$NOME" && $FORCAR -eq 0 ]]; then
      echo "'$NOME' já existe, vou entrar nela."
    else
      mkdir -p "$NOME"/{arquivos,documentos,imagens,backup}
      printf "# %s\nCriado em %s\n" "$NOME" "$HOJE" > "$NOME/LEIA-ME.md"
      echo "Pasta '$NOME' criada e pronta."
    fi
    entrar "$NOME"
    ;;
esac
