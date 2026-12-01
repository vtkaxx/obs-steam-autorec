# obs-steam-autorec

Grava automaticamente no OBS Studio quando jogos **específicos da Steam** são abertos e para a gravação quando eles fecham. Feito para Linux (testado no Arch Linux com KDE Plasma), sem depender de plugins como o Advanced Scene Switcher.

## Como funciona

1. A Steam abre um processo `reaper SteamLaunch AppId=<id>` para cada jogo e o fecha junto com ele.
2. Um script em bash verifica a cada 5 segundos se existe um desses processos com um AppId da sua lista.
3. Quando encontra, manda `recording start` ao OBS pelo **WebSocket** embutido. Quando o jogo fecha, manda `recording stop`.
4. Opcionalmente roda como serviço do `systemd --user`, iniciando junto com a sua sessão.

A captura da imagem é feita à parte pelo [obs-vkcapture](https://github.com/nowrep/obs-vkcapture), que reconecta sozinho toda vez que o jogo abre, sem reselecionar janela.

## Requisitos

- OBS Studio 28 ou mais novo (WebSocket já vem embutido)
- [`obs-cmd`](https://github.com/grigio/obs-cmd) (cliente de linha de comando do WebSocket)
- [`obs-vkcapture`](https://github.com/nowrep/obs-vkcapture) e `lib32-obs-vkcapture` (captura de imagem dos jogos)
- Steam
- `pgrep` (pacote `procps-ng`, já vem na maioria das distros)

No Arch, esses pacotes estão no AUR:

```bash
yay -S obs-cmd obs-vkcapture lib32-obs-vkcapture
```

Para o `lib32-obs-vkcapture`, habilite o repositório `[multilib]` em `/etc/pacman.conf`.

## Instalação

### 1. Ativar o WebSocket no OBS

1. Ferramentas → **Configurações do servidor WebSocket**.
2. Marque **Ativar servidor WebSocket** (porta padrão `4455`).
3. Marque **Ativar autenticação** e defina uma senha. Não clique em "Gerar senha" de novo depois, ou a senha da sua configuração deixa de valer.

Teste a conexão com o OBS aberto:

```bash
obs-cmd --websocket obsws://127.0.0.1:4455/SUA_SENHA recording status
```

> Use `127.0.0.1` em vez de `localhost`. Se `localhost` resolver para IPv6, a conexão pode ser recusada.

### 2. Configurar a captura de imagem

No OBS, adicione a fonte **Game Capture (VkCapture)** à cena.

Para cada jogo, nas opções de inicialização da Steam (Propriedades → Opções de inicialização):

```
obs-gamecapture %command%
```

Alternativa para todos os jogos Vulkan de uma vez, sem editar um por um:

```bash
mkdir -p ~/.config/environment.d
echo 'OBS_VKCAPTURE=1' > ~/.config/environment.d/obs-vkcapture.conf
```

Saia da sessão e entre de novo para valer. Com isso, qualquer programa Vulkan passa a aparecer como possível fonte de captura.

### 3. Instalar o script e a configuração

```bash
git clone https://github.com/SEU_USUARIO/obs-steam-autorec.git
cd obs-steam-autorec

mkdir -p ~/bin ~/.config/obs-autorec
install -m 755 obs-autorec.sh ~/bin/obs-autorec.sh
install -m 600 config.example ~/.config/obs-autorec/config
```

Edite `~/.config/obs-autorec/config` e preencha a senha do WebSocket e os AppIds dos jogos:

```bash
OBS_URL="obsws://127.0.0.1:4455/SUA_SENHA"
APPIDS="1295510|OUTRO_ID"
```

A configuração fica fora do repositório, então a senha não vai para o Git.

### 4. Descobrir o AppId de um jogo

- **Pela URL da loja:** `store.steampowered.com/app/<AppId>/...`
- **Com o jogo aberto:**
  ```bash
  pgrep -af "reaper SteamLaunch AppId=" | grep -o "AppId=[0-9]*" | sort -u
  ```
- **Dos jogos instalados:**
  ```bash
  grep -H '"name"' ~/.local/share/Steam/steamapps/appmanifest_*.acf
  ```
  O número no nome do arquivo (`appmanifest_<AppId>.acf`) é o AppId.

### 5. Testar

Rode o script no terminal, abra um dos jogos da lista e veja se a gravação começa em até 5 segundos e para quando o jogo fecha:

```bash
~/bin/obs-autorec.sh
```

Para ver o que ele está fazendo: `bash -x ~/bin/obs-autorec.sh`.

### 6. Rodar automaticamente (systemd)

```bash
mkdir -p ~/.config/systemd/user
cp obs-autorec.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now obs-autorec.service
```

Comandos úteis:

```bash
systemctl --user status obs-autorec.service
journalctl --user -u obs-autorec.service -f
systemctl --user restart obs-autorec.service   # depois de editar a configuração
systemctl --user disable --now obs-autorec.service
```

Para o OBS abrir junto com o KDE, adicione-o em Configurações → Início e desligamento → Início automático, com o comando `obs --minimize-to-tray`. O script tenta de novo a cada 5 segundos, então funciona mesmo se o OBS abrir depois.

## Limitações

- Só detecta jogos iniciados pela **Steam**. Lutris, Heroic e emuladores precisam de outro gatilho.
- A captura de imagem depende do `obs-vkcapture`: cobre Vulkan (inclusive Proton/DXVK) e OpenGL (com `obs-glcapture`).
- Jogos com anti-cheat agressivo podem recusar a camada de captura.
- A Steam também usa o `reaper` em tarefas auxiliares, mas o filtro por AppId evita quase todos os casos.

## Licença

[MIT](LICENSE)
