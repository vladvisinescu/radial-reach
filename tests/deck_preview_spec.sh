#!/usr/bin/env bash
# Exercise the real preview scripts with no network or access to either game.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$(cd "$tmp" && pwd -P)" RADIALREACH_DECK_HOST=test-deck
repo="$HOME/Zomboid/mods/RadialReach"
mkdir -p "$repo/42" "$HOME/bin"
cp -R "$1/scripts" "$repo/"
printf 'id=KnoxDeck\n' > "$repo/42/mod.info"
printf 'mods\n{\n}\n' > "$repo/../default.txt"
export instance=/home/deck/PZ-Instances/LivingWorld-42.23
export mods="$instance/UserHome/Zomboid/mods"
payload="$HOME$mods/RadialReach/42"
mkdir -p "$payload"
touch "$HOME$instance/launch-living-world" "$HOME$mods/default.txt"
cp "$repo/42/mod.info" "$payload/"

cat > "$HOME/bin/ssh" <<'STUB'
#!/usr/bin/env bash
set -eu
shift 4
test "$1" = test-deck
shift
case "$1" in
    bash)
        test "$4" = "$instance"
        test "$5" = "$mods/RadialReach/42"
        test "$6" = "$mods/default.txt"
        exec bash -s -- "$HOME$4" "$HOME$5" "$HOME$6" ;;
    "python3 - '$mods/default.txt'"|"python3 - '$mods/default.txt' --check")
        echo "$1" >> "$HOME/activation" ;;
    *) exit 1 ;;
esac
STUB
cat > "$HOME/bin/rsync" <<'STUB'
#!/usr/bin/env bash
set -eu
case "${!#}" in
    "$HOME/Zomboid/mods/RadialReach/42/") test "$1" = -acni ;;
    "test-deck:$mods/RadialReach/42/") echo "$1" >> "$HOME/transfers" ;;
    *) exit 1 ;;
esac
STUB
cat > "$HOME/bin/python3" <<'STUB'
#!/usr/bin/env bash
# Activation itself has a separate test. Check only the Mac destination here.
test "$2" = "$HOME/Zomboid/mods/default.txt"
STUB
chmod +x "$HOME/bin/"*
export PATH="$HOME/bin:$PATH"
"$repo/scripts/sync-previews.sh" >/dev/null
test "$(cat "$HOME/transfers")" = $'-a\n-acni'
"$repo/scripts/activate-previews.sh" >/dev/null
test "$(wc -l < "$HOME/activation")" -eq 2

expect_refusal() {
    : > "$HOME/transfers"
    if "$repo/scripts/sync-previews.sh" > "$HOME/output" 2>&1; then exit 1; fi
    grep -q 'Expected the existing Living World preview' "$HOME/output"
    test ! -s "$HOME/transfers"
}

mv "$payload" "$HOME/other"
expect_refusal
test ! -e "$payload"
ln -s "$HOME/other" "$payload"
expect_refusal
unlink "$payload"
mv "$HOME/other" "$payload"
printf 'id=OtherMod\n' > "$payload/mod.info"
expect_refusal
echo '[KnoxDeck test] Living World sync and activation destinations, missing, redirected and wrong-mod guards passed'
