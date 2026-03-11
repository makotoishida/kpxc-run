## KeePassXC + macOS Keychain wrappers

このセットは、KeePassXC の master password を **macOS Keychain** に保存し、必要なときだけ `keepassxc-cli` に渡して使うためのものです。

- `kpxc.sh`: `keepassxc-cli` の薄いラッパー
- `kpxc-run.sh`: KeePassXC の `Notes` フィールドに書いた `.env` 形式を読み取り、指定コマンドへ環境変数注入して実行

`eval` は使いません。

---

## 1. 前提

必要なコマンド:

- `keepassxc-cli`
- macOS の `security`
- `bash`

この README は、2本のスクリプトを `~/bin` に置く前提です。

---

## 2. 配置(.sh拡張子を外して~/bin/にコピー)

```bash
mkdir -p ~/bin
cp ./kpxc.sh ~/bin/kpxc
cp ./kpxc-run.sh ~/bin/kpxc-run
chmod +x ~/bin/kpxc ~/bin/kpxc-run
```

`~/bin` が `PATH` に入っていない場合は、`~/.zshrc` に追加します。

```bash
export PATH="$HOME/bin:$PATH"
```

反映:

```bash
source ~/.zshrc
```

---

## 3. Keychain に KeePassXC master password を保存

例として、`service` 名を `keepassxc-dev` にする場合:

```bash
security add-generic-password -a "$USER" -s "keepassxc-dev" -w
```

本番用などを分けたい場合:

```bash
security add-generic-password -a "$USER" -s "keepassxc-prod" -w
security add-generic-password -a "$USER" -s "keepassxc-personal" -w
```

取得確認:

```bash
security find-generic-password -a "$USER" -s "keepassxc-dev" -w
```

---

## 4. KeePassXC 側の準備

例:

- KDBX ファイル: `~/vault/dev.kdbx`
- エントリー名: `myapp/dev`

そのエントリーの `Notes` に `.env` 形式で書きます。

```dotenv
DATABASE_URL=postgres://app:secret@localhost:5432/myapp_dev
REDIS_URL=redis://localhost:6379/0
APP_SECRET=supersecret
# コメントも可
```

### ルール

- `KEY=value` 形式
- `export KEY=value` も可
- 空行可
- `#` で始まる行はコメント
- `=` の前後に空白は入れない
- 複数行の値は非対応
- 行末コメントは非対応

良い例:

```dotenv
DATABASE_URL=postgres://localhost:5432/app
REDIS_URL=redis://localhost:6379/0
NEXTAUTH_SECRET=abc123
```

避ける例:

```dotenv
DATABASE_URL = postgres://localhost:5432/app
FOO=bar # inline comment
MULTILINE="a
b"
```

---

## 5. `kpxc.sh` の使い方

構文:

```bash
kpxc.sh <service> [keepassxc-cli args...]
```

例:

```bash
kpxc.sh keepassxc-dev ls ~/vault/dev.kdbx
kpxc.sh keepassxc-dev show -q -s -a Notes ~/vault/dev.kdbx myapp/dev
kpxc.sh keepassxc-dev show -q -s ~/vault/dev.kdbx myapp/dev
```

### key file を併用する場合

```bash
export KPXC_KEY_FILE="$HOME/.config/keepassxc/dev.key"
kpxc.sh keepassxc-dev ls ~/vault/dev.kdbx
```

もしくは一時的に:

```bash
KPXC_KEY_FILE="$HOME/.config/keepassxc/dev.key" \
  kpxc.sh keepassxc-dev ls ~/vault/dev.kdbx
```

---

## 6. `kpxc-run.sh` の使い方

構文:

```bash
kpxc-run.sh <service> <kdbx_path> <entry_name> -- <command> [args...]
```

例:

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx myapp/dev -- cargo run
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx myapp/dev -- npm run dev
kpxc-run.sh keepassxc-prod ~/vault/prod.kdbx myapp/prod -- bin/rails s
```

このとき、`Notes` に書いてある内容が環境変数として注入されます。

---

## 7. 実行例

### Rust

想定:

- KDBX: `~/vault/dev.kdbx`
- entry: `my-rust-app/dev`
- Notes:

```dotenv
DATABASE_URL=postgres://app:secret@localhost:5432/rust_app_dev
REDIS_URL=redis://localhost:6379/1
APP_SECRET=dev-secret
RUST_LOG=debug
```

#### 開発実行

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- cargo run
```

#### テスト

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- cargo test
```

#### nextest

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- cargo nextest run
```

#### sqlx migration

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- sqlx migrate run
```

---

### Rails

想定:

- KDBX: `~/vault/dev.kdbx`
- entry: `invoice/dev`
- Notes:

```dotenv
DATABASE_URL=postgres://rails:secret@localhost:5432/invoice_dev
REDIS_URL=redis://localhost:6379/2
RAILS_MASTER_KEY=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
SECRET_KEY_BASE=yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy
RAILS_ENV=development
```

#### サーバ起動

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails s
```

#### console

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails c
```

#### test

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails test
```

#### db:migrate

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails db:migrate
```

---

### Next.js / Node.js

想定:

- KDBX: `~/vault/dev.kdbx`
- entry: `nextapp/dev`
- Notes:

```dotenv
DATABASE_URL=postgres://next:secret@localhost:5432/nextapp_dev
NEXTAUTH_SECRET=xxxxxxxxxxxxxxxx
AUTH_GITHUB_ID=abc123
AUTH_GITHUB_SECRET=def456
NODE_ENV=development
```

#### dev server

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx nextapp/dev -- npm run dev
```

#### build

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx nextapp/dev -- npm run build
```

#### start

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx nextapp/dev -- npm run start
```

#### Prisma migration

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx nextapp/dev -- npx prisma migrate dev
```

---

## 8. よくある使い方を短くする

`~/.zshrc` に alias や関数を足すと楽です。

### alias 例

```bash
alias krun='kpxc-run.sh'
```

例:

```bash
krun keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- cargo run
```

### プロジェクト専用の短縮関数

```bash
rust-dev() {
  kpxc-run.sh keepassxc-dev "$HOME/vault/dev.kdbx" my-rust-app/dev -- "$@"
}

rails-dev() {
  kpxc-run.sh keepassxc-dev "$HOME/vault/dev.kdbx" invoice/dev -- "$@"
}

next-dev() {
  kpxc-run.sh keepassxc-dev "$HOME/vault/dev.kdbx" nextapp/dev -- "$@"
}
```

使い方:

```bash
rust-dev cargo run
rails-dev bin/rails s
next-dev npm run dev
```

---

## 9. トラブルシュート

### `Error: required command not found: keepassxc-cli`

KeePassXC CLI が入っていません。インストールして PATH を通してください。

### `Error: failed to read Keychain item for service: keepassxc-dev`

Keychain にその `service` 名の項目がありません。再登録してください。

```bash
security add-generic-password -a "$USER" -s "keepassxc-dev" -w
```

### `Error: KDBX file not found`

パスを確認してください。`~` を使うときは、シェルから実行していれば通常展開されます。

### `Error: Notes is empty`

対象 entry の `Notes` が空です。`.env` 形式で値を追加してください。

### `Error: invalid line in Notes: ...`

対応していない書式です。`KEY=value` の形に直してください。

---

## 10. セキュリティ上の位置づけ

この構成では:

- KeePassXC の master password を **常時 export しない**
- 必要時だけ Keychain から取り出す
- `eval` を使わない
- 子プロセスへ必要な環境変数だけ注入する

ただし、実行された子プロセスには env が渡るため、アプリ側のログやデバッグ出力には引き続き注意が必要です。

CI では別途、GitHub Actions Secrets などの CI ネイティブ secrets を使う方が自然です。
