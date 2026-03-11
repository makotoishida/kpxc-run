## KeePassXC + macOS Keychain wrappers

This set of scripts stores the KeePassXC master password in **macOS Keychain** and passes it to `keepassxc-cli` only when needed.

- `kpxc.sh`: thin wrapper around `keepassxc-cli`
- `kpxc-run.sh`: reads `.env`-style content from the KeePassXC entry `Notes` field, injects them as environment variables, and runs a command

`eval` is not used.

---

## 1. Requirements

Required commands:

- `keepassxc-cli`
- macOS `security`
- `bash`

This README assumes you put the two scripts under `~/bin`.

---

## 2. Install (remove .sh extension and copy to ~/bin)

```bash
mkdir -p ~/bin
cp ./kpxc.sh ~/bin/kpxc
cp ./kpxc-run.sh ~/bin/kpxc-run
chmod +x ~/bin/kpxc ~/bin/kpxc-run
```

If `~/bin` is not in your `PATH`, add this to `~/.zshrc`:

```bash
export PATH="$HOME/bin:$PATH"
```

Apply the change:

```bash
source ~/.zshrc
```

---

## 3. Store KeePassXC master password in Keychain

Example: use `keepassxc-dev` as the `service` name:

```bash
security add-generic-password -a "$USER" -s "keepassxc-dev" -w
```

If you want to separate environments such as production:

```bash
security add-generic-password -a "$USER" -s "keepassxc-prod" -w
security add-generic-password -a "$USER" -s "keepassxc-personal" -w
```

Check retrieval:

```bash
security find-generic-password -a "$USER" -s "keepassxc-dev" -w
```

---

## 4. KeePassXC setup

Example:

- KDBX file: `~/vault/dev.kdbx`
- Entry name: `myapp/dev`

Write `.env`-style values in the entry `Notes` field:

```dotenv
DATABASE_URL=postgres://app:secret@localhost:5432/myapp_dev
REDIS_URL=redis://localhost:6379/0
APP_SECRET=supersecret
# comments are allowed
```

### Rules

- `KEY=value` format
- `export KEY=value` is also allowed
- Empty lines are allowed
- Lines starting with `#` are treated as comments
- Do not put spaces around `=`
- Multiline values are not supported
- Inline comments at the end of a line are not supported

Good:

```dotenv
DATABASE_URL=postgres://localhost:5432/app
REDIS_URL=redis://localhost:6379/0
NEXTAUTH_SECRET=abc123
```

Avoid:

```dotenv
DATABASE_URL = postgres://localhost:5432/app
FOO=bar # inline comment
MULTILINE="a
b"
```

---

## 5. How to use `kpxc.sh`

Syntax:

```bash
kpxc.sh <service> [keepassxc-cli args...]
```

Examples:

```bash
kpxc.sh keepassxc-dev ls ~/vault/dev.kdbx
kpxc.sh keepassxc-dev show -q -s -a Notes ~/vault/dev.kdbx myapp/dev
kpxc.sh keepassxc-dev show -q -s ~/vault/dev.kdbx myapp/dev
```

### Using a key file

```bash
export KPXC_KEY_FILE="$HOME/.config/keepassxc/dev.key"
kpxc.sh keepassxc-dev ls ~/vault/dev.kdbx
```

Or temporarily:

```bash
KPXC_KEY_FILE="$HOME/.config/keepassxc/dev.key" \
  kpxc.sh keepassxc-dev ls ~/vault/dev.kdbx
```

---

## 6. How to use `kpxc-run.sh`

Syntax:

```bash
kpxc-run.sh <service> <kdbx_path> <entry_name> -- <command> [args...]
```

Examples:

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx myapp/dev -- cargo run
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx myapp/dev -- npm run dev
kpxc-run.sh keepassxc-prod ~/vault/prod.kdbx myapp/prod -- bin/rails s
```

In these cases, the content written in `Notes` is injected as environment variables.

---

## 7. Examples

### Rust

Assumptions:

- KDBX: `~/vault/dev.kdbx`
- Entry: `my-rust-app/dev`
- Notes:

```dotenv
DATABASE_URL=postgres://app:secret@localhost:5432/rust_app_dev
REDIS_URL=redis://localhost:6379/1
APP_SECRET=dev-secret
RUST_LOG=debug
```

#### Run in development

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- cargo run
```

#### Test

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

Assumptions:

- KDBX: `~/vault/dev.kdbx`
- Entry: `invoice/dev`
- Notes:

```dotenv
DATABASE_URL=postgres://rails:secret@localhost:5432/invoice_dev
REDIS_URL=redis://localhost:6379/2
RAILS_MASTER_KEY=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
SECRET_KEY_BASE=yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy
RAILS_ENV=development
```

#### Start server

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails s
```

#### Console

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails c
```

#### Test

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails test
```

#### db:migrate

```bash
kpxc-run.sh keepassxc-dev ~/vault/dev.kdbx invoice/dev -- bin/rails db:migrate
```

---

### Next.js / Node.js

Assumptions:

- KDBX: `~/vault/dev.kdbx`
- Entry: `nextapp/dev`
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

## 8. Shortcuts for common usage

You can add aliases and helper functions to `~/.zshrc`.

### Alias example

```bash
alias krun='kpxc-run.sh'
```

Example:

```bash
krun keepassxc-dev ~/vault/dev.kdbx my-rust-app/dev -- cargo run
```

### Project-specific helper functions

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

Usage:

```bash
rust-dev cargo run
rails-dev bin/rails s
next-dev npm run dev
```

---

## 9. Troubleshooting

### `Error: required command not found: keepassxc-cli`

KeePassXC CLI is not installed. Please install it and make sure it is in your `PATH`.

### `Error: failed to read Keychain item for service: keepassxc-dev`

There is no Keychain item for that `service` name. Please register it again:

```bash
security add-generic-password -a "$USER" -s "keepassxc-dev" -w
```

### `Error: KDBX file not found`

Check the path. When using `~`, it is usually expanded when you run from a normal shell.

### `Error: Notes is empty`

The target entry `Notes` field is empty. Please add values in `.env` format.

### `Error: invalid line in Notes: ...`

The line format is not supported. Please fix it to the `KEY=value` form.

---

## 10. Security considerations

In this setup:

- The KeePassXC master password is **not exported permanently**
- It is read from Keychain only when needed
- `eval` is not used
- Only the required environment variables are injected into child processes

However, since environment variables are passed to the child process, you still need to be careful about application logs and debug output.

For CI, it is usually more natural to use CI-native secrets, such as GitHub Actions Secrets.
