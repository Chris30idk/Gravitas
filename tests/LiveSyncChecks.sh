#!/usr/bin/env bash
# Disposable repositories only. No GitHub, local project edits or Studio required.
set -eu
root=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cd "$tmp"
git init -q -b movement-sprint origin
cd origin
mkdir tests tools
cp "$root/tools/gravitas-live.sh" tools/
touch tests/authority.project.json
echo initial > motion
echo ignored > .gitignore
git add .
git commit -qm initial
publish() {
    echo "$1" > "$tmp/origin/motion"
    git -C "$tmp/origin" commit -qam "$1"
}
for layout in .git .gravitas-git; do
    cd "$tmp"
    git clone -q origin "trial $layout"
    cd "trial $layout"
    if [[ $layout != .git ]]; then mv .git "$layout"; fi
    source tools/gravitas-live.sh
    echo keep > Gravitas-Chase.rbxlx
    touch 'Studio Copy.rbxl' Gravitas.rbxlx.lock Gravitas.rbxl.lock
    clean_checkout
    base=$(repo rev-parse HEAD)
    publish "next $layout"
    echo edit >> motion
    sync_once
    grep -q edit motion
    repo add motion
    sync_once
    [[ $(repo rev-parse HEAD) == "$base" ]]
    repo restore --staged --worktree motion
    echo local > new.luau
    sync_once
    [[ $(repo rev-parse HEAD) == "$base" && -f new.luau ]]
    rm new.luau
    repo switch -qc other
    sync_once
    [[ $(repo rev-parse HEAD) == "$base" ]]
    repo switch -q movement-sprint
    touch "$metadata/MERGE_HEAD"
    sync_once
    [[ $(repo rev-parse HEAD) == "$base" ]]
    rm "$metadata/MERGE_HEAD"
    sync_once
    [[ $(cat motion) == "next $layout" && $(cat Gravitas-Chase.rbxlx) == keep ]]
    sync_once
    repo switch --detach -q
    sync_once
    ! on_branch || exit 1
    repo switch -q movement-sprint
    repo remote set-url origin "$tmp/offline"
    sync_once 2>/dev/null
    [[ $last_message == "Fetch failed"* ]]
    repo remote set-url origin "$tmp/origin"
    publish "online $layout"
    sync_once
    [[ $(cat motion) == "online $layout" ]]
    echo local > motion
    repo commit -qam local
    publish "diverged $layout"
    sync_once
    [[ $(cat motion) == local && $last_message == *diverged* ]]
    echo "PASS $layout local files, in-progress Git, branches, offline recovery and divergence"
done
cd "$tmp"
git clone -q origin guard
cd guard
source tools/gravitas-live.sh
# Simulate a file edited during a fetch. Git must not advance even if the
# incoming change touches a different path.
publish pending
git() {
    command git "$@" || return 1
    if [[ $3 == fetch ]]; then echo local > edit.luau; fi
}
sync_once
unset -f git
[[ $last_message == "Checkout changed"* && $(cat edit.luau) == local && $(cat motion) != pending ]]
rm edit.luau
echo 'PASS edit during fetch'

# Run the actual watch loop with no installed Rojo or network connection.
mkdir "$tmp/bin"
export PATH="$tmp/bin:$PATH"
cat > "$tmp/bin/rojo" <<'STUB'
#!/usr/bin/env bash
[[ "$*" == 'serve tests/authority.project.json --port 34873' ]] || exit 2
if [[ -n ${BUSY:-} ]]; then exit 1; fi
for i in {1..100}; do
    if [[ $(cat motion) == pending ]]; then exit 0; fi
    sleep 0.1
done
exit 3
STUB
chmod +x "$tmp/bin/rojo"
if BUSY=1 bash tools/gravitas-live.sh; then exit 1; fi
sleep 3
[[ $(cat motion) != pending ]]
bash tools/gravitas-live.sh
[[ $(cat motion) == pending ]]
echo 'PASS Rojo arguments, occupied port shutdown and live update'
echo keep > Gravitas-Chase.rbxlx
echo remote > ../origin/Gravitas-Chase.rbxlx
git -C ../origin add .
git -C ../origin commit -qm collision
sync_once
[[ $last_message == *manually* && $(cat Gravitas-Chase.rbxlx) == keep ]]
echo 'PASS incoming Studio place blocked'
