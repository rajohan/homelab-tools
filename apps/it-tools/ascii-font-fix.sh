#!/bin/sh
# ASCII font loading/wrapping, authenticated manifest, and PWA cache revisions.
set -eu
umask 022

asset=/usr/share/nginx/html/assets/ascii-text-drawer-3abd67f7.js
html=/usr/share/nginx/html/index.html
worker=/usr/share/nginx/html/sw.js
patched=bf3e7e720ec6fae10805df047af9ba1b47ecabebf7886523ff10d2fd5fa658a1
html_patched=f51cf114e57d93ab1a4ddbf99f4607c0e07ab8d63bec40faca848e7333af169d
worker_patched=04aec8c0fa547142af110faad8e8042ca8eb2e7b4b919fd43e761893b6e5f87b
temporary=
trap '[ -z "$temporary" ] || rm -f "$temporary"' EXIT

fail() {
    echo 'IT-Tools ASCII fix: unexpected asset; review apps/it-tools/README.md before updating.' >&2
    exit 1
}

checksum() { sha256sum "$1" | cut -d ' ' -f 1; }
check() {
    [ -f "$1" ] || fail
    actual=$(checksum "$1")
    shift
    for allowed do [ "$actual" != "$allowed" ] || return 0; done
    fail
}

# Preflight every input before changing any file. Accept the first URL-only fix too.
check "$asset" "$patched" c0dff444237694c090a84dce4989f7d9f49f7ce6f7d7d5ec2e922a0395ecf821 df0332ec6ca19d9b3d6b14bd887231bf961d47edc5c5b410c41087dd93c79b1c
check "$html" "$html_patched" 7f6832e3114db99a35d957865b28b41511eb449487978330c83890799b179246
check "$worker" "$worker_patched" d2040bb3fe9fb9a7f870bdf05c9fc5108a96c6c9b63c71c2b67d912c32390104

# Literal, single-occurrence replacement; never interpret source as a regular expression.
replace() {
    temporary="$1.ascii-fix"
    awk -v before="$2" -v after="$3" '
        { pos = index($0, before); if (pos) { count++; $0 = substr($0, 1, pos-1) after substr($0, pos+length(before)) } print }
        END { if (count != 1) exit 1 }
    ' "$1" > "$temporary" || fail
    chmod 644 "$temporary"
    mv "$temporary" "$1"
    temporary=
}

if [ "$(checksum "$asset")" != "$patched" ]; then
    if [ "$(checksum "$asset")" = c0dff444237694c090a84dce4989f7d9f49f7ce6f7d7d5ec2e922a0395ecf821 ]; then
        replace "$asset" 'fontPath:"//unpkg.com/figlet@1.6.0/fonts/"' 'fontPath:"//unpkg.com/figlet@1.6.0/fonts"'
    fi
    # Backport upstream breakWord: emit an oversized glyph rather than returning {}.
    replace "$asset" 'function _e(n,i,e){const t={};for(let l=n.length;--l;){let r=z(n.slice(0,l),i,e);if(j(r)<=e.width){t.outputFigText=r,l<n.length?t.chars=n.slice(l):t.chars=[];break}}return t}' 'function _e(n,i,e){for(let t=n.length-1;t>0;t--){const l=z(n.slice(0,t),i,e);if(j(l)<=e.width)return{outputFigText:l,chars:n.slice(t)}}return n.length?{outputFigText:z([n[0]],i,e),chars:n.slice(1)}:{outputFigText:W(i),chars:n}}'
fi
if [ "$(checksum "$html")" != "$html_patched" ]; then
    replace "$html" '<link rel="manifest" href="/manifest.webmanifest">' '<link rel="manifest" href="/manifest.webmanifest" crossorigin="use-credentials">'
fi
if [ "$(checksum "$worker")" != "$worker_patched" ]; then
    replace "$worker" '{url:"assets/ascii-text-drawer-3abd67f7.js",revision:null}' "{url:\"assets/ascii-text-drawer-3abd67f7.js\",revision:\"$patched\"}"
    replace "$worker" '{url:"index.html",revision:"cb230f7f2416a21599c492890d68cdec"}' "{url:\"index.html\",revision:\"$html_patched\"}"
fi
check "$asset" "$patched"
check "$html" "$html_patched"
check "$worker" "$worker_patched"
echo 'IT-Tools ASCII fix: fonts, wrapping, manifest credentials and cache revisions verified.'
