# Strawberry Fever Dreams

Tema completo para [Omarchy](https://omarchy.org) 4 (Hyprland + Quickshell): papel, morangos de olho, caveiras e calda.

[![Assista ao vídeo](capa.jpg)](showcase.mp4)

**[▶ Ver o vídeo](showcase.mp4)** · **[versão para celular](showcase-vertical.mp4)** (39 s, em inglês, com som)

- **Terminal**: título, morango animado e infos do sistema ao abrir
- **Janelas**: soltam adesivos ao abrir, fechar, mover e redimensionar
- **Barra e menus**: calda escorrendo, 144 ícones redesenhados, adesivos em volta do menu
- **Mouse**: 20 cursores
- **Wallpapers**: 9, cada um com versão em pé
- **Descanso de tela**: 7 animações, uma por monitor

## Instalar

Testado só no computador de quem fez. Faça backup do seu `~/.config` antes.

```bash
mkdir -p ~/.config/omarchy/{themes,plugins,hooks/theme-set.d}
cp -r tema ~/.config/omarchy/themes/strawberry-fever-dreams
cp -r motor/plugins/* ~/.config/omarchy/plugins/
cp motor/aplicar-kit ~/.config/omarchy/hooks/theme-set.d/
cp motor/hypr/*.lua ~/.config/hypr/
```

No fim de `~/.config/hypr/hyprland.lua`:

```lua
require("hypr.particulas")
require("hypr.papel")
hl.layer_rule({ match = { namespace = "^ber-particulas$" }, no_anim = true, animation = "none" })
hl.layer_rule({ match = { namespace = "^ber-papel$" }, no_anim = true, animation = "none", order = -10 })
```

No fim de `~/.bashrc`, para a abertura do terminal:

```bash
[[ -r ~/.config/omarchy/plugins/ber.particulas/abertura.bash ]] && source ~/.config/omarchy/plugins/ber.particulas/abertura.bash
```

E ligar:

```bash
for p in vertical-background particulas papel; do omarchy plugin enable ber.$p; done
omarchy theme set strawberry-fever-dreams
```

Trocar de tema desliga tudo e volta ao padrão do Omarchy.

## Créditos

Fontes sob a licença OFL, com os textos em `tema/kit/fontes`: Strawberry Mono, derivada da Fantasque Sans Mono (Nerd Fonts), e New Rocker.
Trilha do vídeo sintetizada por código; narração com a voz sintética [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).
