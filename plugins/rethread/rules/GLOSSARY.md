# Glossary

The words every role uses for the rethread folder's things. Each one means what it says here and nothing else.

**Owner**: The one person a rethread folder serves: whose thinking it keeps, and whose yes its rules ask for. Whoever speaks in one of its sessions is taken to be its owner.
_Avoid_: user (whoever is typing, in any session), client (the owner's customers), the owner's name

**Curator**: A session working on the owner's content for one of the rethread folder's projects, in Cowork or Claude Code.

**Maintainer**: A session changing how rethread runs, in rethread's development repository.
_Avoid_: "Cowork" or "Claude Code" as names for either role.

**Entry**: One file in `wiki/`, covering one topic, written by filing and never by hand.
_Avoid_: note, page, article

**Raw file**: Anything dropped into `raw/`, whatever its kind: something typed, a link, a transcript. Once moved, it is an **archived raw file**. `note-` and `yt-` are filename prefixes, not kinds of thing.
_Avoid_: note, item, capture (capture is the act, not the thing)

**Conclusion**: Something the owner settled in conversation (a decision, a position, or an answer to an open question) and agreed to save as a raw file.
_Avoid_: note, takeaway, learning (that is kept without being settled)

**Learning**: Something the owner took from a source and agreed to keep, without settling what they think or will do about it. It is labelled as learned, names its source, and is dated when the source said it. A later conclusion may settle it.
_Avoid_: takeaway, conclusion, lesson

**Lesson**: Something doing the work taught about how to do it better, that the owner agreed to keep. It belongs to the skill for that work, and carries no client or project details. It is the owner's content, an overlay on the plugin's skill that keeps winning over it across plugin updates until the owner retires it.
_Avoid_: learning (that comes from a source), conclusion

**Source**: A raw file that is neither a conclusion nor a learning: material in someone else's words (a video transcript, an email, a meeting summary, a web page, a dropped file) that the owner saved for a reason. Its claims are dated when the source said them, and they go stale.
_Avoid_: note, raw (`raw/` is where it waits, not what it is)

**Distilling**: Cutting one source down around the owner's reason for saving it, with every claim dated when the source said it, into a distilled source. The close of a conversation does it; translate never does.
_Avoid_: translating, filing (a conclusion or a learning is filed, a source is distilled)

**Distilled source**: One file in `sources/`, made by distilling one source. Someone else's claims, never part of the wiki (`SOURCES.md`).
_Avoid_: note, entry (an entry is in `wiki/` and holds what the owner settled or learned)

**Filing**: Putting a conclusion or a learning where it belongs: into the entry it bears on, and, for a conclusion that is a decision, under the project README's *Decisions*.
_Avoid_: translating (a source is distilled, a conclusion or a learning is filed)

**Proposed change**: What filing would write for one conclusion or learning, shown to the owner before anything is written: for each entry, or project's *Decisions*, it would change, the text added, rewritten or removed, with the earlier wording beside the new. Its bookkeeping (frontmatter, index line, *As of* and *Source* lines) follows from it and isn't shown. Filing writes only a proposed change the owner said yes to.
_Avoid_: preview, diff

**Decision**: A choice the owner made between options, with the reason for it. Only a decision goes under a project README's *Decisions* or into a `decision:` atom. A position, an answer or a learning goes into the entry it bears on.
_Avoid_: using "decision" for any conclusion

**Next step**: Something the owner said they want to do or look into inside the rethread folder, with no date to do it by. It stays open, under *Next* in the README of the project it's for, until they say it is done or dropped.
_Avoid_: to-do, action item, task, commitment

**Cowork session**: A conversation in Cowork. Its host is Anthropic's cloud, or, in some desktop apps, the Mac; the client app it was opened from doesn't say which.
_Avoid_: chat session, local session

**Code session**: A Claude Code session, from the Code tab or the terminal. A **Mac Code session** runs on the Mac; a **cloud Code session** runs in Anthropic's cloud, which holds no content.
_Avoid_: Cowork code session

**Client app**: The app and device the owner types into. It never defines a kind of session.
_Avoid_: client (the owner's customers), surface, platform

**Desktop**: The Claude desktop app, as a client app, on the Mac that holds the rethread folder.
_Avoid_: local (say which host instead)

**Host**: Where a session's hooks and its own tools run: the Mac, or Anthropic's cloud.
_Avoid_: environment, "cloud" as the opposite of desktop

**Reach**: Whether a session can use the rethread folder's content on the Mac: **direct** (it runs there), **bridged** (through the open desktop app, to what the owner has allowed) or **none**.
_Avoid_: access, online, connected

**Carried**: Arrives with the session, reach or not, such as an account skill, a plugin with the shared rules in its `rules/` (`AGENTS.md` *Where the rules are read from*), or a project's Instructions line.

**Reached**: Read from the rethread folder, so it needs reach, such as the owner's content, the rethread folder's `scripts/`, or a project's `INSTRUCTIONS.md`.

**Rethread folder**: The folder on the owner's Mac that holds their rethread content. It is named `rethread` or `rethread-<suffix>` (`rethread-studio`, say), or, set up before the rename, `second-brain` or `second-brain-<suffix>`. The owner chooses the name, and may change it within those patterns. It may be anywhere, and it is known by the `RETHREAD.md` or `BRAIN.md` at its top, which setup writes, not by its name or its `AGENTS.md`.
_Avoid_: the brain, brain folder, second brain (positioning only, never the folder's name)

**Release**: The commit on `main` that sets the next version of each plugin the marketplace lists that changed since its own last release, after the change merged. Only the release workflow makes one; a PR never sets a version.

**Release zip**: One plugin at one version, as a zip an owner downloads from the repository's GitHub Releases page and uploads to Claude where the marketplace can't be reached. Each version has one, published after it is set and never replaced.
_Avoid_: release (the commit that sets a version), package, bundle

**Add-on**: A task skill a project may use, as a plugin of its own beside Rethread in the same marketplace, which an owner installs only if they want it. Rethread's own plugin holds its processes and names no add-on. An add-on that reads the rethread folder says it needs Rethread when Rethread isn't there.
