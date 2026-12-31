# Rethread

Rethread is a plugin for Claude that lets your next conversation start from what you have already worked out, so you don't have to explain it again.

- **You decide what's kept.** What a conversation settles is kept only on your yes to the exact words, asked once, at the end of it. A source you bring is saved as it is.
- **Every claim says where it came from.** Each one says whether you decided it or a source said it, and when.
- **Your content is plain files on your Mac.** The sources you bring (links, transcripts, documents) and what you settle are kept in one folder, organized by project. Next steps are kept with them, and you can ask about them project by project.
- **It is one plugin,** with optional add-ons.

**What it needs:** a Mac and the Claude desktop app. A phone reaches the folder only while the desktop app is open. Windows isn't supported.

Rethread is an independent project. It is not made or endorsed by Anthropic.

## Where to start

- **To install it and set up your folder:** at claude.ai/plugins, add `rranauro/rethread` as a marketplace and install `rethread` from it. [`plugins/rethread/README.md`](plugins/rethread/README.md) has each step, and what to do where the marketplace isn't offered.
- **To develop it:** [`DEVELOPING.md`](DEVELOPING.md), and [`CLAUDE.md`](CLAUDE.md) for a Claude Code session.
- **How it works, in full:** [`plugins/rethread/rules/README.md`](plugins/rethread/rules/README.md).

## Reporting a problem

Open an issue at https://github.com/rranauro/rethread/issues. Say which version you have (ask Claude "which version of rethread do you have?") and what happened. Issues are public, so never paste anything from your rethread folder into one.

## Contributing

For anything but a small fix, open an issue first, so the change is agreed before you make it. Then:

1. Fork the repository and make your change on a branch.
2. Run `bin/test`, and fix what fails.
3. Open a pull request into `main`.

Leave the plugins' versions alone: the release workflow sets them after the merge. The workflows on a pull request from outside run once the maintainer allows them, and the maintainer merges every pull request. What you contribute is under the [MIT licence](LICENSE), as the rest is. [`DEVELOPING.md`](DEVELOPING.md) says how the repository is laid out and how a change is released.

## This repository

The `rethread` plugin is the product, and it lives in [`plugins/rethread/`](plugins/rethread/). The rest of this repository is tooling for developing and releasing it. The shared rules every session follows are in [`plugins/rethread/rules/`](plugins/rethread/rules/), once, and are edited there.

## Licence

Rethread is under the [MIT licence](LICENSE).
