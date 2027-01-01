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
- **Painel**: relógio, calendário, previsão do tempo e uso do PC no fundo do monitor menor

![Painel com relógio, calendário, previsão, morangos que enchem com o uso, programas, discos e internet](painel.jpg)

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
hl.layer_rule({ match = { namespace = "^ber-painel$" }, no_anim = true, order = -20 })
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

### Painel (opcional)

```bash
omarchy plugin enable ber.painel
omarchy bar use ber.painel   # tira a barra do monitor do painel; com um monitor só, ela fica
```

- Aparece em português ou inglês, conforme o idioma do Omarchy.
- Clique em processador, vídeo, memória ou disco para ver os detalhes e quem está usando; o ✕ fecha o programa, depois de perguntar.
- Clique no relógio para alarmes e timers. Eles tocam com o PC no mudo e o acordam se estiver suspenso, mas não com ele desligado. O som pode ser um dos 5 prontos, um arquivo ou um link do YouTube (com `yt-dlp`; o YouTube às vezes recusa).
- Placa de vídeo: só NVIDIA; sem ela, esse quadro some. Temperaturas em °C.
- A previsão vem do [Open-Meteo](https://open-meteo.com) a cada 30 min, para o local escolhido no clima do Omarchy ou, sem um, o da sua rede (`geo.omarchy.org`).
- Desligar: `omarchy bar reset` e `omarchy plugin disable ber.painel`.

### Virar página ao trocar de workspace (opcional)

Precisa do Hyprland com configuração em Lua. Depois de `require("hypr.papel")`, em `~/.config/hypr/hyprland.lua`, ponha `require("hypr.virada")` e ligue:

```bash
omarchy plugin enable ber.virada
```

A troca espera uma foto da tela (cerca de 0,1 s). De ou para uma janela em tela cheia, ela é imediata. Desligar: `omarchy plugin disable ber.virada`.

Trocar de tema desliga os efeitos e volta ao padrão do Omarchy. O painel continua, com as cores do tema novo e sem os adesivos.

## Créditos

Fontes sob a licença OFL, com os textos em `tema/kit/fontes`: Strawberry Mono, derivada da Fantasque Sans Mono (Nerd Fonts), e New Rocker.
Trilha do vídeo sintetizada por código; narração com a voz sintética [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).
