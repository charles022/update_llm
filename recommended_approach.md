## Best Fedora install: official Anthropic `dnf` repo

Yes — **dnf can handle Claude Code updates now**. Anthropic publishes a signed RPM repository for Fedora/RHEL, with **stable** and **latest** channels. Package-manager installs do **not** auto-update through Claude Code itself; updates come through normal system upgrades, which is what you want. ([Claude Platform Docs][1])

### Recommended: stable channel

Use **stable** unless you specifically want every release immediately.

```bash
sudo tee /etc/yum.repos.d/claude-code.repo <<'EOF'
[claude-code]
name=Claude Code
baseurl=https://downloads.claude.ai/claude-code/rpm/stable
enabled=1
gpgcheck=1
gpgkey=https://downloads.claude.ai/keys/claude-code.asc
EOF

sudo dnf install claude-code
```

During install, dnf should ask you to trust the GPG key. Verify the fingerprint matches:

```text
31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE
```

Anthropic lists that fingerprint in the official docs. ([Claude Platform Docs][1])

Then run:

```bash
claude
```

You’ll be prompted to log in. Claude Code requires a Claude Pro, Max, Team, Enterprise, or Console/API account; the free Claude.ai plan does not include Claude Code access. ([Claude Platform Docs][1])

## Updating

Since this is installed through dnf, update it like any other RPM package:

```bash
sudo dnf upgrade --refresh claude-code
```

Or just include it in normal system updates:

```bash
sudo dnf upgrade --refresh
```

## Stable vs latest

Anthropic’s RPM repo has two channels: **stable** and **latest**. Stable is usually about a week behind and skips releases with major regressions; latest receives every release as soon as it ships. ([Claude Platform Docs][1])

To switch to latest:

```bash
sudo sed -i 's|rpm/stable|rpm/latest|' /etc/yum.repos.d/claude-code.repo
sudo dnf upgrade --refresh claude-code
```

For your Fedora workstation, I’d use **stable** unless you are actively testing Claude Code features.

## If dnf did not work

The next-best official method is Anthropic’s native installer:

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

That method installs to your user environment and **auto-updates in the background**. ([Claude Platform Docs][2])

But since Fedora has an official dnf repo, I would **not** use the curl installer unless the RPM repo fails for some reason.

## Avoid npm unless needed

Anthropic still supports npm:

```bash
npm install -g @anthropic-ai/claude-code
```

But for Fedora, this is worse than dnf because it adds Node/npm global-package management into the path. Anthropic also explicitly says **not** to use `sudo npm install -g` because it can cause permission and security issues. ([Claude Platform Docs][1])

## Clean up old installs first

Before installing with dnf, check whether you already have another `claude` binary:

```bash
which -a claude
```

If you previously installed with npm:

```bash
npm uninstall -g @anthropic-ai/claude-code
```

If you previously used the native installer:

```bash
rm -f ~/.local/bin/claude
rm -rf ~/.local/share/claude
```

Then install through dnf. That avoids path conflicts where your shell might keep launching an older user-installed binary instead of `/usr/bin/claude`.

[1]: https://docs.anthropic.com/en/docs/claude-code/setup "Advanced setup - Claude Code Docs"
[2]: https://docs.anthropic.com/en/docs/claude-code/quickstart "Quickstart - Claude Code Docs"



Yes. **Claude Code is the CLI.** The dnf package is named:

```bash
claude-code
```

but the command you run is:

```bash
claude
```

So on Fedora, the best CLI install is still:

```bash
sudo tee /etc/yum.repos.d/claude-code.repo <<'EOF'
[claude-code]
name=Claude Code
baseurl=https://downloads.claude.ai/claude-code/rpm/stable
enabled=1
gpgcheck=1
gpgkey=https://downloads.claude.ai/keys/claude-code.asc
EOF

sudo dnf install claude-code
```

Then start it from any project directory:

```bash
cd /path/to/project
claude
```

Updates are handled by dnf:

```bash
sudo dnf upgrade --refresh claude-code
```

Anthropic’s docs specifically say their signed RPM repo supports Fedora/RHEL via `dnf`, and package-manager installs update through the normal system upgrade workflow. ([Claude Platform Docs][1])

One important detail: **don’t also install it with npm or the curl installer** unless you intentionally want a separate user-level install. Check for conflicts with:

```bash
which -a claude
```

Ideally you should see something like:

```bash
/usr/bin/claude
```

[1]: https://docs.anthropic.com/en/docs/claude-code/setup?utm_source=chatgpt.com "Advanced setup - Claude Code Docs"


## Mostly no — not for **Antigravity CLI**

For **Claude Code**, the clean Fedora path is an official `dnf`/RPM repo.

For **Antigravity CLI**, Google’s official docs currently recommend the installer script for macOS/Linux:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

The CLI command is:

```bash
agy
```

Google’s Antigravity CLI install page says the platform-specific scripts are used to **install or upgrade** the binary. ([Google Antigravity][1])

## Best Fedora approach for Antigravity CLI

Use the official script, then update by rerunning it:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

Verify:

```bash
command -v agy
agy --version
```

Update later:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

I would **not** try to force this into `dnf` unless Google publishes a dedicated CLI RPM package. A homemade RPM would make dnf “track” it, but you would still be responsible for packaging each new release correctly.

## Optional: make updating cleaner

Create a simple updater command:

```bash
mkdir -p ~/.local/bin

cat > ~/.local/bin/update-antigravity-cli <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

curl -fsSL https://antigravity.google/cli/install.sh | bash
agy --version
EOF

chmod +x ~/.local/bin/update-antigravity-cli
```

Then update with:

```bash
update-antigravity-cli
```

## What about dnf?

Google does list an RPM repository for the **Antigravity Linux app/package**, but that is separate from the CLI install path. The Linux download page shows an RPM repo for Fedora/RHEL/SUSE-style systems, while the general Antigravity download page lists the CLI separately with the `curl ... install.sh | bash` method. ([Google Antigravity][2]) ([Google Antigravity][3])

The RPM repo shown by Google currently uses:

```ini
gpgcheck=0
```

That is less ideal than Claude Code’s signed RPM repo, where dnf verifies package signatures. So for **CLI-only**, I would use Google’s official CLI script rather than the RPM repo.

## Recommended setup

For your Fedora machine:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
command -v agy
agy
```

Then update manually with:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

So the answer is:

| Tool                    |     Best Fedora install |                                        Updates handled by dnf? |
| ----------------------- | ----------------------: | -------------------------------------------------------------: |
| Claude Code CLI         |       Official RPM repo |                                                            Yes |
| Antigravity CLI         | Official install script |                                                             No |
| Antigravity desktop app |  Google RPM repo exists | Likely yes, but less clean because repo docs show `gpgcheck=0` |

[1]: https://antigravity.google/docs/cli-install?utm_source=chatgpt.com "Install Antigravity CLI"
[2]: https://antigravity.google/download/linux?utm_source=chatgpt.com "Google Antigravity Download Linux"
[3]: https://antigravity.google/download?utm_source=chatgpt.com "Google Antigravity Download"


## No — not the same as Claude Code

**Codex CLI does not currently have an official Fedora/RHEL `dnf` repo like Claude Code does.** OpenAI’s official Codex CLI docs list the Linux install path as the standalone installer, with upgrade done by rerunning that installer. They also list npm and Homebrew as alternatives, but not `dnf`/RPM. ([OpenAI Developers][1])

## Best Fedora install method

Use the official standalone installer:

```bash
curl -fsSL https://chatgpt.com/codex/install.sh | sh
```

Then run:

```bash
codex
```

On first run, it prompts you to sign in with ChatGPT or use an API key. OpenAI says Codex is included with ChatGPT Plus, Pro, Business, Edu, and Enterprise plans. ([OpenAI Developers][1])

## Better/safer variant

Instead of piping directly to `sh`, you can download, inspect, then run:

```bash
curl -fsSLo /tmp/codex-install.sh https://chatgpt.com/codex/install.sh
less /tmp/codex-install.sh
sh /tmp/codex-install.sh
```

Then verify:

```bash
command -v codex
codex --version
```

## Updating Codex CLI

Since `dnf` does **not** manage it, update by rerunning the installer:

```bash
curl -fsSL https://chatgpt.com/codex/install.sh | sh
```

OpenAI’s docs explicitly list rerunning the installer as the standalone upgrade method. ([OpenAI Developers][1])

## Optional updater command

```bash
mkdir -p ~/.local/bin

cat > ~/.local/bin/update-codex-cli <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

curl -fsSLo /tmp/codex-install.sh https://chatgpt.com/codex/install.sh
sh /tmp/codex-install.sh
codex --version
EOF

chmod +x ~/.local/bin/update-codex-cli
```

Then update with:

```bash
update-codex-cli
```

## Avoid npm unless you specifically want npm-managed updates

OpenAI’s GitHub repo also lists:

```bash
npm install -g @openai/codex
```

and Homebrew as package-manager alternatives. ([GitHub][2])

But on Fedora, I’d avoid npm for this unless you already manage global Node tools that way. The standalone installer is the cleaner current default.

## Clean up old installs first

Check for duplicate installs:

```bash
which -a codex
```

If you previously installed with npm:

```bash
npm uninstall -g @openai/codex
```

Then reinstall using the standalone installer.

## Bottom line

| Tool                | Fedora install                 | Updates                       |
| ------------------- | ------------------------------ | ----------------------------- |
| **Claude Code CLI** | Official RPM repo              | `sudo dnf upgrade`            |
| **Codex CLI**       | Official standalone installer  | Rerun installer               |
| **Codex via npm**   | `npm install -g @openai/codex` | `npm update -g @openai/codex` |

For Fedora, I’d use the **standalone Codex installer**, not npm, and keep `update-codex-cli` as the simple update command.

[1]: https://developers.openai.com/codex/cli "CLI – Codex | OpenAI Developers"
[2]: https://github.com/openai/codex "GitHub - openai/codex: Lightweight coding agent that runs in your terminal · GitHub"

