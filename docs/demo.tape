# Terminal recording for the README. Re-record from the project folder with:
#   vhs docs/demo.tape && gif2webp -m 6 docs/demo.gif -o docs/demo.webp && rm docs/demo.gif
# Needs: vhs, tmux, jq, the .venv set up, Docker running. Port 8000 must be free.
# WARNING: it runs `docker compose down -v`, which wipes the local database first.

Output docs/demo.gif

Set Shell "bash"
Set FontFamily "Liga SFMono Nerd Font"
Set FontSize 16
Set Width 1600
Set Height 860
Set Padding 20
Set Theme "Catppuccin Mocha"
Set TypingSpeed 35ms
Set Framerate 20

# Off camera: clean prompt, fresh database, a tmux split (server left, client right).
Hide
Type `export PS1='$ ' && source .venv/bin/activate && docker compose down -v >/dev/null 2>&1; tmux -L demo kill-server 2>/dev/null; clear; echo RE""ADY` Enter
Wait+Screen@60s /READY/
Type "tmux -L demo -f /dev/null new -s demo 'bash --norc' \; set -g status off \; split-window -h -l 38% 'bash --norc'" Enter
Sleep 1s
Type "# client: requests from curl" Enter
Ctrl+B
Type "o"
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
