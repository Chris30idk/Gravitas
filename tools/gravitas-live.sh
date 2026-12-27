#!/usr/bin/env bash
# Run from the checkout root. Only the foreground Rojo session owns a watcher.
set -u
export PATH="/usr/bin:$PATH"
branch=movement-sprint
project=tests/authority.project.json
metadata=.git
if [[ ! -e .git && -d .gravitas-git ]]; then metadata=.gravitas-git; fi
repo() { git --git-dir="$metadata" --work-tree=. "$@"; }
on_branch() { [[ $(repo symbolic-ref -q HEAD) == "refs/heads/$branch" ]]; }

# Ignore untracked Studio saves and locks in the project root only. Tracked
# edits always pause updates, even if the edited file is normally ignored.
places=()
exclude_places=()
for suffix in rbxl rbxlx rbxl.lock rbxlx.lock; do
    places+=(":(top,icase,glob)*.$suffix")
    exclude_places+=(":(exclude,top,icase,glob)*.$suffix")
done
clean_checkout() {
    local state tracked extra gitdir
    gitdir=$(repo rev-parse --absolute-git-dir) || return 1
    for state in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer index.lock; do
        [[ ! -e $gitdir/$state ]] || return 1
    done
    tracked=$(repo status --porcelain=v1 -uno) || return 1
    [[ -z $tracked ]] || return 1
    extra=$(repo ls-files --others --exclude-standard -- . ':(exclude,top).gravitas-git' \
        "${exclude_places[@]}") || return 1
    [[ -z $extra ]]
}

last_message=
report() {
    if [[ $1 != "$last_message" ]]; then
        printf '[Gravitas] %s\n' "$1"
        last_message=$1
    fi
}

sync_once() {
    local before target
    if ! on_branch; then report "Paused. Switch back to $branch before testing."; return; fi
    if ! clean_checkout; then report "Paused for local files or a Git operation. Check git status."; return; fi
    before=$(repo rev-parse --verify HEAD) || return 1
    if ! repo fetch --quiet --no-tags --no-recurse-submodules origin \
            "refs/heads/$branch:refs/remotes/origin/$branch"; then
        report "Fetch failed. Keeping local files and retrying."
        return
    fi
    target=$(repo rev-parse --verify "refs/remotes/origin/$branch^{commit}") || return 1
    if [[ $before != "$target" ]]; then
        if ! repo merge-base --is-ancestor "$before" "$target"; then
            report "Paused. Local history is ahead or diverged. Review it in Git."
            return
        fi
        # Never replace the running launcher, repository metadata or local places.
        if ! repo diff --quiet "$before" "$target" -- "${places[@]}" ':(top,icase).gravitas-git' \
                'Start Gravitas.cmd' tools/gravitas-live.sh; then
            report "Paused. A launcher or place file changed. Review and update manually."
            return
        fi
        # A fetch can take time. Check again before touching the working tree.
        if ! on_branch || [[ $(repo rev-parse HEAD) != "$before" ]] || ! clean_checkout; then
            report "Checkout changed during fetch. Skipping this update."
            return
        fi
        if ! repo merge --quiet --ff-only --no-autostash --no-overwrite-ignore "$target"; then
            report "Update blocked by Git. Check the message above."
            return
        fi
        printf '[Gravitas] Updated to %.7s. Restart Play after Rojo syncs.\n' "$target"
    fi
    report "Watching origin/$branch at ${target:0:7}."
}

watch_updates() {
    export GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never GIT_HTTP_LOW_SPEED_LIMIT=1 GIT_HTTP_LOW_SPEED_TIME=20
    sleep 2 # Let Rojo report an occupied port before the first fetch.
    while :; do
        sync_once || report "Git check failed. Retrying."
        sleep 8
    done
}

main() {
    if ! on_branch || [[ ! -f $project ]]; then
        echo "Open the Gravitas checkout on $branch. No branch was changed."
        return 1
    fi
    if ! command -v rojo >/dev/null; then echo 'Rojo is missing from PATH.'; return 1; fi
    echo 'Connect GravitasTrial on localhost:34873. Keep this window open. Ctrl+C stops it.'
    watch_updates &
    watcher=$!
    trap 'kill "$watcher" 2>/dev/null || true' EXIT
    rojo serve "$project" --port 34873
    local result=$?
    if (( result != 0 )); then
        echo 'Rojo stopped. If port 34873 is busy, close the old Rojo server first.'
    fi
    return "$result"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main; fi
