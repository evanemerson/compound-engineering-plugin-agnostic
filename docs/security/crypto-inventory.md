# Crypto inventory — compound-engineering (cepa plugin)

Checked: 2026-12-06 from the WSL dev box (OpenSSH 9.6p1, OpenSSL 3.0.13,
curl 8.5.0 on OpenSSL 3.0.13, gh 2.88.1).
Background: orca-lab `docs/research/2026-12-05-pq-crypto-statement.md`.
The main risk is recorded traffic that is decrypted later ("harvest now,
decrypt later"), so key exchange on the wire comes first.

This file holds names and locations only. It holds no key, token or secret
value.

## Scope

- **Servers this repo deploys to: none.** The repo ships a Claude Code plugin
  as a Git repository. It has no app, no host, no deploy step.
- **Endpoints this repo serves: none.**
- **Endpoints this repo uses:** GitHub (SSH and HTTPS), the OB1 brain on
  Supabase (opt-in), and GitHub Actions. The plugin runs inside Claude Code,
  which calls the Anthropic API; that row is context, not a repo choice.

## How the PQ status was measured

| Probe | Command (run 2026-12-06) |
|---|---|
| SSH key exchange | `ssh -v -o BatchMode=yes git@github.com exit 2>&1 \| grep 'kex: algorithm:'` |
| TLS, local client | `openssl s_client -connect <host>:443 -servername <host>` (OpenSSL 3.0.13 cannot offer ML-KEM) |
| TLS, server PQ support | `docker run --rm alpine:3.22` with OpenSSL 3.5.10: `openssl s_client -connect <host>:443 -servername <host> -groups X25519MLKEM768:X25519`, then read `Negotiated TLS1.3 group` / `Peer Temp Key` |
| Commit signature | `gh api repos/<repo>/commits/<sha> --jq .commit.verification`, then `gpg --list-packets` on the signature and `gpg --show-keys` on `https://github.com/web-flow.gpg` |

A server that answers `X25519MLKEM768` to the 3.5 client supports hybrid PQ.
A connection is only hybrid when the **client** also offers it. This box's
curl and OpenSSL (3.0.13) do not, so every curl/OpenSSL-based call from here is
classical X25519 today, even to a server that supports hybrid.

## Inventory

PQ status: **yes** = PQ-only, **hybrid** = classical + PQ key exchange in use,
**no** = classical only, **unknown** = not verifiable here.

| # | What | Where it lives | Algorithm / key size | Expiry | Who controls it | PQ status |
|---|---|---|---|---|---|---|
| 1 | Git remote `origin` (SSH transport) | `git@github.com:evanemerson/compound-engineering-plugin-agnostic.git` | Kex `sntrup761x25519-sha512@openssh.com` (seen). GitHub host key `ssh-ed25519` | n/a | GitHub (server), Evan (client OpenSSH 9.6p1) | **hybrid** |
| 2 | SSH user key for GitHub auth | `~/.ssh/id_ed25519` (private), `.pub` registered on GitHub | Ed25519, 256-bit | none set | Evan | **no** (auth signature; not a recorded-traffic risk, see note 3) |
| 3 | GitHub HTTPS for `gh` CLI and REST API | `api.github.com:443`, `github.com:443`, `codeload.github.com:443` | TLS 1.3, AES-128-GCM, group **X25519** even when ML-KEM is offered. Cert ECDSA P-256, Sectigo DV E36 | certs 2027-01-25 / 2027-01-27 | GitHub | **no** |
| 4 | `gh` OAuth token (used by repo scripts and `/cepa:*` commands) | `~/.config/gh/hosts.yml` (account `evanemerson`; scopes `repo`, `workflow`, `read:org`) | Bearer token sent over row 3 | no expiry shown by `gh auth status` | Evan / GitHub | **no** (rides row 3) |
| 5 | Plugin marketplace install | `~/.claude/plugins/known_marketplaces.json` source `github` → `evanemerson/compound-engineering-plugin-agnostic`; loaded clone `~/.claude/plugins/marketplaces/cepa` has an SSH `origin` | Same as row 1 for `git fetch`; `claude plugin update` path not traced | n/a | GitHub, Claude Code | **hybrid** (fetch over SSH); **unknown** for any HTTPS step inside `claude plugin update` |
| 6 | OB1 brain client (opt-in) | `plugins/cepa/scripts/brain-client.sh`, `brain-backfill.sh`; contract in `plugins/cepa/skills/brain/SKILL.md` | HTTPS to `<project>.supabase.co`. Server negotiates **X25519MLKEM768** with an ML-KEM client. This box's curl (OpenSSL 3.0.13) gets **X25519**. Cert ECDSA P-256, Google Trust Services WE1 | cert 2027-01-22 | Supabase (server); Evan (client curl) | **no** from this box today; **hybrid** once curl links OpenSSL 3.5+ |
| 7 | Brain secrets and config | main checkout `.env.local` (gitignored; found via `--git-common-dir`). Names: `BRAIN_URL`, `MCP_ACCESS_KEY`, `BRAIN_WORKSPACE_ID`. Optional overrides: `BRAIN_ENV_FILE`, `BRAIN_PARTICIPANTS_FILE`, `BRAIN_BACKFILL_STATE` | `MCP_ACCESS_KEY` is a shared API key sent as the `x-brain-key` header over row 6 (kept off argv via a mode-600 curl config) | no expiry known | Evan (Supabase project owner) | **no** (rides row 6; rotate after row 6 goes hybrid) |
| 8 | CI runners | `.github/workflows/*.yml`, all `runs-on: ubuntu-latest` | GitHub-hosted. Self-hosted runners registered: 0 (`gh api .../actions/runners`) | n/a | GitHub | **unknown** (runner ↔ GitHub traffic is inside GitHub's network) |
| 9 | CI token | `GH_TOKEN: ${{ github.token }}` in `changelog.yml`, `model-pins.yml`, `mutation-sweep.yml`, `residual-integrity-main.yml`, `writeback-gap.yml`. No repo `secrets.*` are used | Per-job `GITHUB_TOKEN` | expires at job end | GitHub | **unknown** (short-lived; low HNDL value) |
| 10 | Commit signing (squash merges) | Commits on `main` made by `gh pr merge` | GitHub web-flow key `B5690EEEBB952194`, **RSA 4096**, OpenPGP, SHA-256 digest; `verified: true` | key has no expiry | GitHub | **no** (signature; "trust now, forge later" risk) |
| 11 | Commit signing (local commits) | `git config` | None: no `user.signingkey`, `commit.gpgsign` unset | n/a | Evan | n/a (unsigned) |
| 12 | Tag and release signing | Tags `v*` (annotated), GitHub Releases | Unsigned (no PGP/SSH signature block in tags) | n/a | Evan | n/a (unsigned) |
| 13 | Package signing | Plugin ships as a Git repo; no npm/PyPI package | None; integrity rests on rows 1 and 5 | n/a | Evan | n/a |
| 14 | Branch protection on `main` | GitHub repo settings | Not protected (API 404 "Branch not protected") | n/a | Evan | n/a (control, not crypto) |
| 15 | Claude Code → Anthropic API (context) | Claude Code runtime, not this repo | Server negotiates **X25519MLKEM768** with an ML-KEM client. Client side is Claude Code's own TLS stack; not traced | n/a | Anthropic | **unknown** (server is hybrid-ready) |
| 16 | Local Orca CLI and graphify | `orca-ide` IPC, local `graphify` | Local process / socket, no network crypto | n/a | Evan | n/a |

## Notes

1. **Third-party algorithms.** GitHub (rows 1, 3, 8–10), Supabase (row 6) and
   Anthropic (row 15) choose their own server algorithms and certificates.
   The values above are what the probes saw on 2026-12-06. They can change
   without notice.
2. **GitHub HTTPS is classical today.** GitHub picked X25519 even with
   X25519MLKEM768 offered first. Git over SSH (row 1) is the only GitHub path
   with PQ key exchange. Keep `origin` and `gh`'s `git_protocol` on SSH.
3. **Signatures are not the HNDL risk.** Ed25519 and RSA signatures (rows 2,
   10) cannot be "decrypted later". Their risk is future forgery, which is the
   slower migration path in the background doc.
4. **The client is the blocker for the brain.** Supabase already supports
   hybrid. The fix is on this box: a curl built on OpenSSL 3.5+ (Ubuntu
   24.04 ships 3.0.13). Until then, treat `MCP_ACCESS_KEY` as exposed to
   recording and rotate it after the client upgrade.
5. **OpenSSH 9.6p1** gives `sntrup761x25519`. OpenSSH 10.x would move row 1
   to `mlkem768x25519-sha256` (NIST ML-KEM).

## Open items (not done in this PR)

- Upgrade the WSL box's OpenSSL/curl to 3.5+ so rows 6 and 7 go hybrid, then
  rotate `MCP_ACCESS_KEY`.
- Upgrade OpenSSH to 10.x (row 1 → ML-KEM).
- Trace the HTTPS calls inside `claude plugin update` (row 5) and Claude
  Code's client TLS (row 15).
- Re-probe GitHub HTTPS (row 3) after GitHub announces hybrid TLS.
