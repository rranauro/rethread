# Rethread

Rethread is a plugin for Claude that lets your next conversation start from what you have already worked out, so you don't have to explain it again.

- **You decide what's kept.** What a conversation settles is kept only on your yes to the exact words, asked once, at the end of it. A source you bring is saved as it is.
- **Every claim says where it came from.** Each one says whether you decided it or a source said it, and when.
- **Your content is plain files on your Mac.** The sources you bring (links, transcripts, documents) and what you settle are kept in one folder, organized by project. Next steps are kept with them, and you can ask about them project by project.
- **It is one plugin,** with optional add-ons.

**What it needs:** a Mac and the Claude desktop app. A phone reaches the folder only while the desktop app is open. Windows isn't supported.

Rethread is an independent project. It is not made or endorsed by Anthropic.

## Where to start

- **To install it and set up your folder:** [`plugins/rethread/README.md`](plugins/rethread/README.md).
- **To develop it:** [`DEVELOPING.md`](DEVELOPING.md), and [`CLAUDE.md`](CLAUDE.md) for a Claude Code session.
- **How it works, in full:** [`plugins/rethread/rules/README.md`](plugins/rethread/rules/README.md).

## This repository

The `rethread` plugin is the product, and it lives in [`plugins/rethread/`](plugins/rethread/). The rest of this repository is tooling for developing and releasing it. The shared rules every session follows are in [`plugins/rethread/rules/`](plugins/rethread/rules/), once, and are edited there.
