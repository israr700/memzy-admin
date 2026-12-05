# Memzy Admin (com.israr.memzy.admin)
Upload memes (videos/images) to Cloudinary, manage categories, sticker packs, reports and the app notice.
Data lives in Firebase project memzy-5b3b3 (Firestore + Auth). Developed by Israr.

First time (Termux):
    cd ~ && mkdir -p memzy-admin && cd memzy-admin
    unzip -o /sdcard/Download/MemzyAdmin_v1.zip
    git init -b main && git add -A && git commit -m "Memzy Admin v1"
    gh repo create memzy-admin --public --source=. --push
    sleep 20; gh run watch
    rm -rf /sdcard/Download/MemzyAdmin
    gh run download $(gh run list -L 1 --json databaseId -q '.[0].databaseId') -n MemzyAdmin -D /sdcard/Download/MemzyAdmin
