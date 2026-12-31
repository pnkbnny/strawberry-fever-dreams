# Carregado pelo ~/.bashrc: toca a abertura e, ate o primeiro comando, redesenha quando a janela muda de tamanho.
if [[ $(</proc/$PPID/comm) =~ ^(foot|alacritty|kitty|ghostty)$ ]]; then
  _abertura=~/.config/omarchy/plugins/ber.particulas/abertura
  "$_abertura"
  _abertura_livre=1
  # PS0 e expandido logo antes de cada comando; a conta no indice desliga o redesenho.
  PS0="$PS0"'${_abertura_nada[_abertura_livre=0]}'
  _abertura_redesenha() {
    local prompt=${PS1@P}
    "$_abertura" parada && printf '%s' "${prompt//[$'\001\002']/}"
  }
  trap '((_abertura_livre)) && _abertura_redesenha' WINCH
fi
