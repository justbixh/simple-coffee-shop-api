# Terminal recording for the README. Re-record from the project folder with:
#   vhs docs/demo.tape && gif2webp -m 6 docs/demo.gif -o docs/demo.webp && rm docs/demo.gif
# Needs: vhs, tmux, jq, zsh-syntax-highlighting (brew install zsh-syntax-highlighting), the .venv set up, Docker running. Port 8000 must be free.
# WARNING: it runs `docker compose down -v`, which wipes the local database first.

Output docs/demo.gif

Set Shell "zsh"
Set FontFamily "MesloLGS Nerd Font Mono"
Set FontSize 16
Set Width 1600
Set Height 860
Set Padding 20
# Catppuccin Mocha colours on a near-black background.
Set Theme { "name": "Mocha Dark", "background": "#0a0a0f", "foreground": "#cdd6f4", "cursor": "#f5e0dc", "selection": "#585b70", "black": "#45475a", "red": "#f38ba8", "green": "#a6e3a1", "yellow": "#f9e2af", "blue": "#89b4fa", "magenta": "#f5c2e7", "cyan": "#94e2d5", "white": "#bac2de", "brightBlack": "#585b70", "brightRed": "#f38ba8", "brightGreen": "#a6e3a1", "brightYellow": "#f9e2af", "brightBlue": "#89b4fa", "brightMagenta": "#f5c2e7", "brightCyan": "#94e2d5", "brightWhite": "#a6adc8" }
Set TypingSpeed 35ms
Set Framerate 20

# Off camera: clean prompt (zsh -f skips ~/.zshrc; PS1 comes from the env), fresh database, a tmux split (server left, client right).
Hide
Type `export PS1='$ ' VIRTUAL_ENV_DISABLE_PROMPT=1 && source .venv/bin/activate && docker compose down -v >/dev/null 2>&1; tmux -L demo kill-server 2>/dev/null; clear; echo RE""ADY` Enter
Wait+Screen@60s /READY/
Type "tmux -L demo -f /dev/null new -s demo 'zsh -f -o interactivecomments' \; set -g status off \; split-window -h -l 38% 'zsh -f -o interactivecomments'" Enter
Sleep 1s
# Colour commands as they are typed (zsh-syntax-highlighting), in each pane.
Type `for f in /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ~/.config/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do [[ -f $f ]] && source $f && break; done; clear` Enter
Sleep 500ms
Type "# client: requests from curl" Enter
Ctrl+B
Type "o"
Type `for f in /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ~/.config/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do [[ -f $f ]] && source $f && break; done; clear` Enter
Sleep 500ms
Type "# server: the API and its logs" Enter
Sleep 500ms
Show

# 1. Start MySQL. First start: creates the menu table and 8 items.
Type "docker compose up -d --wait" Enter
Sleep 2.5s
# MySQL takes about 10 s to initialise the first time. Skip the wait.
Hide
Wait+Screen@60s /Healthy/
Show
Sleep 1s

# 2. Start the API. No --reload here: it prints the full folder path, which would show your home folder.
Type "uvicorn app.main:app --no-access-log" Enter
Wait+Screen@30s /startup complete/
Sleep 1.5s

# 3. Switch to the client pane and call the API.
Ctrl+B
Type "o"
Type `curl -s "localhost:8000/menu?category=coffee" | jq` Enter
Sleep 3.5s
Type `curl -s -X POST localhost:8000/menu -H 'Content-Type: application/json' -d '{"name":"Mocha","category":"coffee","price":"4.95"}' | jq` Enter
Sleep 5s

# Off camera: stop the API and close tmux. MySQL keeps running.
Hide
Ctrl+B
Type "o"
Ctrl+C
Sleep 500ms
Type "tmux -L demo kill-server" Enter
