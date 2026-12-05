# Memzy Admin (com.israr.memzy.admin)
v2.0: memes + sound stickers upload, categories, sticker packs, users (block/unblock), inbox (chat with users),
notifications to all / one user, open/close the whole app, reports, app notice.
Data lives in Firebase project memzy-5b3b3 (Firestore + Auth). Developed by Israr.

First time (Termux):
    cd ~ && mkdir -p memzy-admin && cd memzy-admin
    unzip -o /sdcard/Download/MemzyAdmin_v1.zip
    git init -b main && git add -A && git commit -m "Memzy Admin v1"
    gh repo create memzy-admin --public --source=. --push
    sleep 20; gh run watch
    rm -rf /sdcard/Download/MemzyAdmin
    gh run download $(gh run list -L 1 --json databaseId -q '.[0].databaseId') -n MemzyAdmin -D /sdcard/Download/MemzyAdmin

Update:
    cd ~/memzy-admin && unzip -o /sdcard/Download/MemzyAdmin_v2.zip
    git add -A && git commit -m "Admin v2.0" && git push
    sleep 20; gh run watch
