---
name: save
description: Save a source, a settled conclusion, a learning or a lesson into the owner's rethread folder, their second brain, as a new file, or, if it still can't reach the rethread folder after asking for its folder where it can, say plainly that it is not saved. Use in a session of the rethread folder, the owner's second brain (one whose instructions send it to the rethread folder's AGENTS.md, as a Cowork project's do, or the curate skill's in Claude Code) when the owner pastes, links or drops something to save, asks to save a conclusion or keep a learning or a lesson, or keeps one at the close of a conversation. In any other session, save only when the owner names the rethread folder ("rethread" or "second brain") or one of its projects. In any session at all, use it when the owner asks which version of the save skill this is.
---

# Save

How a source, a settled conclusion, a learning or a lesson gets into the rethread folder, the folder on the owner's Mac that *Reach* below finds ("the rethread folder" below). **raw/ is the only inbox**; a lesson goes to `lessons/`. In the rethread folder, `GLOSSARY.md` says what each of them is, and `README.md` *What waits in raw* how their names tell them apart. Paths below are relative to it.

Saving only writes a new file. It never summarizes, never edits an existing file in `raw/` or `lessons/`, and never commits.

This is version 1.34.0. Asked which version of the save skill this is, answer with that and do nothing else.

**Where its rules are read from.** The shared rules this skill names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `rethread` plugin's copies, in its `rules/`, two folders up from this skill's folder, in Cowork on either host and in Claude Code alike (on a cloud host that is `/mnt/skills/plugin-files/rethread/rules/`). A path under `plugins/rethread/` is the plugin's own, beside `rules/`. Every other path below is the rethread folder's.

## Where this applies

**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.

- **In the rethread folder:** a session whose instructions send it to the rethread folder's `AGENTS.md`, as a Cowork project's do, and as the `curate` skill's do in Claude Code, with reach or not. Everything below applies.
- **Anywhere else** (a Code session `curate` hasn't made a project's curator, a conversation outside the rethread folder's projects): offer nothing, and save nothing unless the owner names the rethread folder, by its name or one of its projects', as *Named from outside* below says. "Save this" alone is about the work in front of you and is not them saying so. When they do name it, save what they asked for as below, its file and nothing more: beyond *Lessons* below and a project's name, read no wiki, source or project of the rethread folder's, asking the owner for anything a template would take from one, and write nothing of the rethread folder's in the repository you are in. File nothing, and tell them the next session in the rethread folder will file it, that a source waits to be distilled, or that a lesson counts from now.

### Named from outside

How the owner names the rethread folder in a session anywhere else:

- **By its name:** "rethread", or the other name the description gives it. Save as below, the request for the folder under *Reach* included.
- **By one of its projects' names,** only where *Reach* finds the rethread folder among the folders this session already has. List the names of the folders in its `projects/`, and read nothing inside them. The owner's words name a project when they match one of those names as whole words, ignoring case and reading a hyphen as a space ("the <project name> project" matches `projects/<project-name>/`). Anything else is not a project's name. Never look for the rethread folder, or ask for it, because a project was named: without it, leave a project's name alone, as any other request to save, and say nothing about the rethread folder.
  Once a name matches, confirm once before saving: "Save this to the <Project> project in your rethread folder?" A yes saves there, with that project, though only a conclusion records it, as `project:`: a source, a learning or a lesson saves as it would otherwise, the name saying only which folder is meant. A no writes nothing, and leaves the request to the work in front of you. Where two folders this session has both hold that project, the confirmation names both and asks which, in place of *Reach*'s question. A folder without that project doesn't count.
- **"project", "thread" or "conversation" alone** names no project, so nothing is saved: like "save this" alone, it is about the work in front of you.

"Not saved" is the answer only when the rethread folder's name was said and *Reach* finds no folder.

## Reach

Reach is whether this session can use the rethread folder's content on the Mac. Look before you say anything is saved or will be.

**Ask first.** In a Cowork session with the tools for the Mac there but no folder holding a marker (none attached, or not the rethread folder's), ask for access to it first, before you answer the request, then look again in what the owner gives. Never give the no-reach answer before you have asked. Outside the rethread folder's sessions, a project's name never makes this request (*Named from outside*).

**Which folder is the rethread folder.** The rethread folder is the one that holds `RETHREAD.md` or `BRAIN.md` at its top, its marker: setup writes `RETHREAD.md`, and a folder set up before the rename holds `BRAIN.md`. Its name, `AGENTS.md` or `raw/` don't make a folder the rethread folder: only a marker does. It may be anywhere on the Mac. A folder this session's instructions name as the rethread folder, or say how to find, counts as one it has, and is the rethread folder only if it holds a marker. Where they say how to find it and that finds none, there is no reach. Look at the top of each folder this session has:

- **One holds a marker:** that is the rethread folder, and you have reach.
- **None does:** ask the owner for their rethread folder, the one they set up, and look again in what they give. In a Cowork session with the tools for the Mac, that is the request for access above, made whether no folder is attached or not that one. If the owner declines, or the tools aren't there, there is no reach.
- **Two or more do:** ask the owner which one this conversation is about, and use only that one from then on. Never read, save or file in the other, wiki included.

Say so when a folder is almost the rethread folder, and don't take it for one. A folder named as `plugins/rethread/hooks/brain-names` in it lists (`rethread` or `second-brain`), or one of those names followed by `-<suffix>`, with no marker, isn't set up: the plugin's `setup` skill does that. A marker in a folder named outside that pattern is a rethread folder whose folder was renamed: tell the owner the house rules don't guard it until it is named back into the pattern, then use it.

A cloud Code session has no reach. Never create `raw/`, or a marker, `RETHREAD.md` or `BRAIN.md`.

**With no reach**, answer a request to save with these words, and no others but the line *Lessons* below asks for: "Not saved. It is still in this conversation." Claim nothing else, such as that it can or will be saved later, or is queued or remembered anywhere. Say why only if the owner asks. Put it nowhere else instead, such as Cowork's memory or an output file.

**When the owner asks again in the same conversation**, look again from the start, since reach can come back (opening the desktop app on the Mac brings it back, after one request for the folder). If it is there, save it from the conversation, by everything below. The day the owner settled it or kept it may then be past: if the conversation doesn't show which, use today. If only part of it is still in the conversation, ask the owner for the rest rather than rebuilding it.

## Lessons

With reach, before you use this skill, list the lessons waiting for it (`python3 scripts/lessons waiting save`, or each file in `lessons/save/` whose header has no `folded:` line), read those you haven't read in this conversation, and follow them all. Where one and this skill disagree, the lesson wins, as `AGENTS.md` *Lessons* says. Where you can't look, say once in the conversation, "I may be missing recent lessons for this skill.", and go on.

## Sources

A source is someone else's words that the owner saved for a reason. Whatever its kind, saving records two things nobody else can supply later:

- **Why the owner saved it**, as `why:`, in their words. Distilling cuts the source down around that reason. Ask once if they didn't say; if they still don't, write `why: ""` so the gap is visible. Never make one up.
- **When the source said it**, as `said:` (a transcript's is `published:`), because its claims go stale from that date, not from the day it was saved. Include it only if the owner gave it or it's in the source itself; leave the line out otherwise, and don't guess. `captured:` is always today.

Anything else missing that a kind's template asks for: ask once, then go with what you have. Keep the source exactly as it came: don't clean it up, trim it, or fix its formatting. The raw file is the record; distilling does the cutting.

**Its content is kept when it is saved**, before it is discussed, so a later session can read it whether or not it is ever distilled. A link's header says how: `content: fetched`, with the day as `fetched:`, or `content: pasted`. Any kind says `content: none` when there is none.

**When the content can't be had** (a paywall, a login, a page that won't load, a video with no transcript to hand), tell the owner at once, and ask them to paste it or drop the file. If they have nothing to give, save the source anyway, whatever its kind, with `content: none` in its header and a body that opens `Content not kept: <why not>.` Anything you did get, such as a paywall's preview, goes below that line.

**When the owner supplies the content later**, leave the saved file as it is, in `raw/` or `archive/`, and save what they supplied as a new source, by the template for what it is: a pasted page, a transcript, a dropped file. Carry over the saved file's `title:` and `why:`, and its `url:` and `said:` (or `published:`) where it has them, to a dropped file's companion too. `captured:` is still today. Add one line to the header, which ties the two together: `completes: <the saved file's name, as it was in raw/>`.

### A pasted transcript

The owner provides the transcript, the video's URL, and one line on why it caught their eye. A video's URL alone is saved by this template too, with no transcript (*Sources* above says how), and never as a web page: there is nothing to fetch.

- **No URL:** leave `url:` empty; distilling flags it as unresolved.
- **Title and channel:** take them from what the owner pasted or said. If neither appears, ask.
- **Published date:** the day the video went up, as `published:`.

Write `raw/yt-<title-slug>-<captured-date>.md`, where the slug is the title in lowercase with hyphens, and the date is today's in `YYYY-MM-DD` form:

```markdown
---
title: "<video title>"
url: <video URL, or empty>
channel: <channel name>
published: <YYYY-MM-DD, only if known>
captured: <today, YYYY-MM-DD>
source: youtube-paste
why: "<the owner's one line>"
---

<the transcript exactly as pasted: timestamps, repetition and all>
```

### An email

The owner pastes or forwards the email. Take the subject as the title and the sender as `from:` (a name or an organization, not an address). `said:` is the day it was sent.

Write `raw/email-<subject-slug>-<captured-date>.md`:

```markdown
---
title: "<subject>"
from: <who sent it>
said: <YYYY-MM-DD it was sent, only if known>
captured: <today, YYYY-MM-DD>
source: email
why: "<the owner's one line>"
---

<the email as it came, quoted replies and all; leave out only attachments, which are saved as files below>
```

### A web page or link

The owner gives a URL, maybe with a line of context. Giving a link to save is their request to fetch that page, and no other: fetch it now. `said:` is the page's own date, if it shows one or the owner gave it.

Keep what the page says in its own words, all of it, title, byline and date included. Leave out only what surrounds it: menus, ads, links to other pages. A tool that answers with a summary of the page hasn't got its content, and neither has a page cut short by a paywall or a login. Get that page's words with another tool, or treat it as content that can't be had.

Write `raw/link-<title-slug>-<captured-date>.md`, taking the title from the page, or else from the owner or the URL:

```markdown
---
title: "<page title>"
url: <the URL>
content: <fetched, pasted or none>
fetched: <today, YYYY-MM-DD, only with content: fetched>
said: <YYYY-MM-DD, only if known>
captured: <today, YYYY-MM-DD>
source: web-page
why: "<the owner's one line>"
---

<what the page says. Anything else the owner said about it goes at the end, as they wrote it, under a heading `## From the owner`. Where the page has that heading of its own, end with it even if they said nothing, and write `_nothing_` under it, since only the last one is the owner's>
```

### A meeting summary

The owner pastes a summary of a meeting, or what was jotted down during it, their own or an automatic one. `said:` is the day it was held.

Write `raw/meeting-<title-slug>-<captured-date>.md`:

```markdown
---
title: "<what the meeting was>"
said: <YYYY-MM-DD it was held, only if known>
captured: <today, YYYY-MM-DD>
source: meeting-summary
why: "<the owner's one line>"
---

<the summary as pasted>
```

### A dropped file

The owner drops a file into `raw/` (a PDF, a `.txt`, a `.zip`, anything) or asks you to save one there. A file carries no header, so you write a companion file beside it that holds the why and names the file. Leave the file's own name and bytes as they are; archiving names it. The one exception is a name starting `note-` or `learning-`, which `raw/` reserves for conclusions and learnings (`README.md` *What waits in raw*): a source saved under either would be filed into the wiki, and under `note-` as the owner's own thinking. Ask the owner to rename it (or, if you are saving it, save it under a `file-` name) before writing the companion.

Write `raw/file-<title-slug>-<captured-date>.md`, where `file:` is the dropped file's name exactly as it sits in `raw/`:

```markdown
---
title: "<what the file is>"
file: <the file's name in raw/>
captured: <today, YYYY-MM-DD>
source: file
why: "<the owner's one line>"
---

<anything the owner said about it; may be empty>
```

If the file says when it was written (a statement date, a report date), distilling reads it from the file.

## A conclusion from the conversation

Something you and the owner settle (a decision, a position, an answer to an open question) may be a conclusion. Don't stop to ask about each one as it comes up: the `close` skill gathers them into one list. Save one before that when the owner asks for it. Either way, write it only if the owner says yes, at close or by asking. Never save one silently: if every settled-sounding turn became a raw file, `raw/` would fill with noise. The one exception is a ticket the owner has just had filed in another repo: filing it at their request is their yes to save the conclusion that records it (`AGENTS.md`, *Tickets in other repos*), not to file it: that waits for their yes to its proposed change.

Write `raw/note-<slug>-<date>.md`, where the date is the day the owner settled it:

```markdown
---
title: "<the conclusion, in a few words>"
date: <the day the owner settled it, YYYY-MM-DD>
source: <cowork-conversation, or claude-code-conversation from a Code session>
project: <the folder name under projects/ it bears on: in Cowork, this project's, unless its instructions have the owner choose another; from a Code session in the rethread folder, the one AGENTS.md gives a topic with no project, if no project fits; from outside the rethread folder, the project the owner named (*Named from outside*), or, where they named none, the one they say, so ask>
---

<the conclusion in the owner's words, with the reason if one was given. A few sentences, not a transcript of the chat.>
```

**A next step for another project.** When the conclusion opens or closes a next step for a project other than the one the thread is in (`AGENTS.md` *Next steps*), add a line to the header: `next_step: open`, `next_step: done` or `next_step: dropped`. The body is the step in the owner's words, and for `done` or `dropped`, how it closed.

## A learning from the conversation

When the owner takes something from an article, a video or any other source without settling what they think or will do about it, it may be a learning. As with a conclusion, leave it for close unless the owner asks for it sooner, and write it only if the owner says yes. Never keep one silently. If they have settled it, it is a conclusion instead (above); if you can't tell which, ask them.

The source need not be saved, but the learning must say whose claim it is:

- **`from:`** is who said it and in what (`Jo Park, in the video "Designing with agents"`). Ask once if it isn't clear; with no source it isn't a learning, so don't write it.
- **`said:`** is when the source said it, taken from the source or from the owner, never guessed. Where it isn't known, leave the line out and write `captured:` in its place: the day the source was saved, or today if it wasn't.
- **`cites:`** is where the source can be found: its file in `sources/` or `archive/`, else its URL. Leave the line out when there is neither.

Write `raw/learning-<slug>-<date>.md`, one learning to a file, where the date is the day the owner kept it:

```markdown
---
title: "<the learning, in a few words>"
date: <the day the owner kept it, YYYY-MM-DD>
source: learning
from: "<who said it, and in what>"
said: <YYYY-MM-DD the source said it; or captured: in its place>
cites: <a path in sources/ or archive/, or a URL; left out if neither>
---

<what the source claims, in a sentence or two, as the owner took it. Not what they make of it.>
```

It has no `project:` line: a learning goes only into the wiki, so it doesn't wait for anything a project's instructions ask of a conclusion.

## A lesson from the work

When doing the work teaches something about how to do it better (an order that worked, a mistake to avoid), it may be a lesson. As with a conclusion, leave it for close unless the owner asks for it sooner, and write it only if the owner says yes. Never keep one silently. What a source says about how to work is a learning instead, and a choice that holds for one project is a conclusion.

- **It names the skill it improves,** which is the folder it goes in: the skill's own name (`save`, for one that runs as `rethread:save`). Ask once if it isn't clear. It may be one not made yet, or one the rethread folder doesn't own: then tell the owner that only the rethread folder's sessions will follow it.
- **No client, personal or project details,** because what it teaches is folded into a skill other work uses, and may reach other owners' installs. Word it as a method. Where it can't be said without them, don't write it, and tell the owner.
- **The owner sees its exact text first.** Before you write it, show the owner its exact text, title and body, and write only that, once they say yes to it. A request to keep one, even in passing ("one thing for next time: …"), is not a yes to its words. At close, the list item is where they saw it, so don't ask again.
- **It says no more than the owner said or agreed to.** Anything you would add, such as a reason they didn't give or a second point, stays out: offer it separately, as a lesson of its own, for its own yes.

Write `lessons/<skill>/<slug>-<date>.md`, one lesson to a file, where the date is the day the owner kept it, making the folder if it isn't there:

```markdown
---
title: "<the lesson, in a few words>"
date: <the day the owner kept it, YYYY-MM-DD>
---

<what to do, and why, in the words the owner said yes to. A few sentences.>
```

It is never filed. It waits there, and counts each time its skill runs, until it is folded into the skill (`AGENTS.md` *Lessons*).

## Names

A dropped file keeps whatever name it came with, unless it starts `note-` or `learning-` (*A dropped file* above); these rules are for the files you write.

The name must be one `scripts/slugify` leaves unchanged; if you can run commands, `bash scripts/slugify "<name>"` prints it. In short: lowercase words joined by hyphens, the date last, at most 60 characters before the date, and none of the words it strips (`transcript`, `recording`, `export`, `final`, `draft`, `copy of`, `v1`, `v2` and so on).

If that name is already taken in its folder, put `-2`, `-3` and so on **before** the date (`note-pricing-2-2026-11-01.md`). Never overwrite.

**In a Cowork session, or a project's curator in Claude Code, create a file in `raw/` with one shell command on the Mac**, which fails if the name is taken: `set -o noclobber; cat > <path> <<'EOF'`, the text, then `EOF`. Copying a file over from the cloud, or Claude Code's own file tools, can't promise that, so the house rules refuse them there. For a file already on the Mac, such as a dropped one, use `cp -n` or `mv -n`. Where the house rules say what is wrong with a capture, fix that and save it again.

## After writing

1. **Look at the file** where you wrote it, before you say it is saved: list it, and read it back. If it isn't there whole, it is not saved; say so, and what went wrong.
2. **Tell the owner** the path you wrote, and for a source, whether its content was kept.
3. **In the rethread folder**, a conclusion or a learning is filed right after, by this session, as `AGENTS.md` *Filing* says, once the owner has said yes to its proposed change. For a lesson, tell the owner which skill it waits for. A source waits to be distilled, when the owner closes a conversation that discussed it (the `close` skill).
