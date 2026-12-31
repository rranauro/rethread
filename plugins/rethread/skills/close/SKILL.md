---
name: close
description: Keeps only what you say yes to, at the end of a conversation. Close a conversation by gathering what it hasn't kept yet (the wiki entries it would write, sources it read that aren't saved, next steps, rethread's own among them, and changes to a project's README, and to its other content the conversation made stale) into one list, and keeping what the owner says yes to. Use only in a session of the rethread folder (one whose instructions send it to the rethread folder's AGENTS.md, as a Cowork project's do, or the curate skill's in Claude Code), when the owner asks to close, wrap up or keep what came of the conversation, or to offer it, once in a conversation, as the talk winds down with something not kept or a choice to make.
---

# Close

How what came of a conversation gets kept in the rethread folder, the folder on the owner's Mac that the `converse` skill's *Reach* finds ("the rethread folder" below): one list, one yes, and what they keep is written then, with nothing left waiting. Paths below are relative to it. `GLOSSARY.md` there says what each kind of thing is.

This is version 1.59.0.

**Where its rules are read from.** The shared rules this skill names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `rethread` plugin's copies, in its `rules/`, two folders up from this skill's folder, in Cowork on either host and in Claude Code alike. A path under `plugins/rethread/` is the plugin's own, beside `rules/`. Every other path below is the rethread folder's.

## Where this applies

**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.

- **In the rethread folder:** a session whose instructions send it to the rethread folder's `AGENTS.md`, as a Cowork project's do, and as the `curate` skill's do in Claude Code, with reach or not.
- **Anywhere else** (a Code session `curate` hasn't made a project's curator, a conversation outside the rethread folder's projects): don't close, and don't offer to. The owner can still have one thing saved there by naming the rethread folder or one of its projects, as the `converse` skill's *Named from outside* says.

## When to close

When the owner asks, any number of times. Unasked, offer it when the talk winds down and there is something on the list, or a choice a project adds (below): one line, "Close this conversation?", at most once in a conversation, whatever they answer and however long it then goes on. Nothing else starts it. A conversation that is never closed needs nothing done about it: its sources are already saved, and the rest stays where it was said.

## The list

Look back over the whole conversation, not only its end, and gather what it hasn't kept. If part of it is no longer there for you to read, say the list may be missing some of it.

Put everything in one numbered list, in one message, each item marked as what it is and worded as it would be kept:

- entry: each wiki entry the conversation would create or change, with what it would write there, worked out as `AGENTS.md` *Writing entries* step 1 says: the text added, rewritten or removed, with the earlier wording, word for word, beside the new. Each claim carries its tag, as `WIKI.md` *Tagging claims* says: `decided` for what the owner settled (a decision, a position, an answer), in their words, with the reason if they gave one; `per` its source for what they took from a source without settling it, with whose claim it is and when it was said, linking the source. Go through each source the conversation discussed, saved in it or earlier, and list as a `per` claim each thing the owner took up from it (agreed with, built on, or said they'd use) without settling it; a source discussed with nothing taken from it gives no claim. Include only what they took up, not everything a source said.
- source: each source the conversation read that isn't saved yet, with the reason the owner gave for it, so a claim that cites it can link it. A source the owner brings is saved as it is brought (the `converse` skill), so this is one that couldn't be saved then, with no reach, say. A page only looked up to answer a question, or read while looking back over what the owner has, isn't one, unless a claim on the list cites it.
- next step for rethread: what doing the work in this conversation taught about how rethread or one of its skills should work, as a next step for the `rethread` project (`AGENTS.md` *Next steps*). Say on the item that it stays in this rethread folder, the owner's own record: nothing sends it to rethread's maintainer, who sees it only where the owner is the maintainer or takes it to them. Name the skill it is about by its own name, without a plugin's in front; where no skill covers that work, ask on the item which one it is for, which may be one not made yet, and where it is about rethread rather than one skill, say so. Word it with no client, personal or project details: where it can't be said without them, leave it out and say so. Show its heading and body as they will be written, with no more than the owner said or agreed to: anything you would add to it is its own item, a step of its own, for its own yes. Where the rethread folder has no `projects/rethread/INSTRUCTIONS.md`, say on the item that keeping it sets that project up (*The rethread project* below).
- next step: an action the conversation raised that the owner hasn't turned down, as *Next step* (`GLOSSARY.md`) says, in their words, even one they never committed to. A summary's closing suggestion counts. Name the project it would go to: it becomes a step only on their yes, kept as a file of its own in the `next/` of the project they choose, or, where none fits, where `AGENTS.md` *Next steps* says. One they said is done or dropped isn't on the list: it was closed when they said so.
- README change: for a project this conversation looked back over, the change to its README, as the `converse` skill (*A project*) words it; and, for a project other than this session's own, a decision the owner settled for it, or the record of a ticket filed for it (`AGENTS.md` *Tickets in other repos*), with the earlier wording beside the new where it rewrites any. A dated line carries the day what it says happened or was settled, not the day of the close; where the conversation doesn't show that day, ask on the item.
- content change: for this session's own project, each file in its `content/`, README included, that says something this conversation has since made untrue (work it finished, a decision it changed, a fact the owner corrected, in the wiki too), with the change that fixes it, the earlier wording beside the new, dated as a README change is. Look for them: search the project's `content/` for what the conversation did or corrected. A change to a README that is already a README change on the list isn't listed again.

**A decision for this session's own project** goes under its README's *Decisions* as it is settled (`AGENTS.md` *For the curator*), and on the list as a `decided` claim in the entry it bears on, if it bears on one. Say on the item that the README has it already.

Where you can't run the scripts (`AGENTS.md` *Scripts*), show nothing an entry would get: say the entries can't be written in this session, and that what they would keep is still in this conversation.

Say whether a claim is `decided` or `per` a source by what the owner did, not by how strong it sounds. Something they neither settled, nor took from a source, nor were taught by the work about how rethread runs is none of these, and is not on the list. Where you can't tell which it is, say so on that item, and go by their answer. Ask here, too, whose claim a `per` claim is, where you can't tell; a source's reason and date are taken as the `converse` skill's *Sources* says. What they don't answer stays a visible gap, and a `per` claim with no source is left out; nothing else is asked after their yes, but what a changed item would now write (*The owner's answer*).

A project's own instructions may add a choice for the owner to make at close, such as which project the conversation belongs to. Put it in the same message as the list, and only once in a conversation: a later close goes by the answer they gave. Where there is one and the list is empty, the choice is still shown. An answer may need more from them, such as what setting up a new project asks: that is the one thing to ask after their yes, before you write anything that depends on it. Where they leave it unanswered, say what waits on it, keep the rest, and list what waited at the next close.

End by asking once: is this right to keep, and is there anything to strike? If there is nothing to list, and no choice to make, say so and stop.

## What isn't on it

- **What is already kept:** a claim already in the entry, a step already kept, and a source already saved.
- **What a project's README was given as it was settled** (`AGENTS.md` says what goes there and when), such as a decision under *Decisions*. Don't ask about the README line again, and never write it there twice: a decision already there is listed only as its `decided` claim in an entry.
- **What the owner turned down**, here or earlier in the conversation.
- **What an earlier close covered.** Where this conversation was closed before, list only what came up since then, and nothing the owner said no to in it: a no is final (`AGENTS.md` *Writing entries*). A list shown with no reach, or one the owner never answered, closed nothing, so what was on it is still to be listed, and so is anything they kept that couldn't be written.

## With no reach

Reach is as the `converse` skill says, and you look the same way before you ask the owner for anything: with the tools for the Mac there but no rethread folder, ask for access to it first.

Show the list all the same, then: "None of this is saved. It is still in this conversation." Don't ask for a yes, and claim nothing else: not that it will be kept later, or is remembered anywhere. Write nothing, and put it nowhere else, such as Cowork's memory or an output file. When the owner asks again, look again from the start, and if reach is there, show the list afresh and ask.

## The owner's answer

Keep nothing without the owner's yes to the list. A yes from before they saw the list isn't one, and nor is silence or a change of subject. One yes covers everything they left on it, what each entry would get included: don't ask again item by item.

- **Striking an item keeps the rest.** Keep every item they didn't strike, as it stands.
- **Where they change one** (its words, its tag, its entry, its project), keep it as they changed it. What they were shown no longer holds for that entry, nor where a choice the project adds sends it somewhere other than shown: before writing it, show what it would write now and ask their yes to that, the one thing asked after their yes to the list. Without that yes, nothing is written to that entry.
- **A no strikes everything.** Write nothing, and don't offer again. Nothing is left waiting, and nothing is offered at the start of a later session.

## Keeping it

In this order, in this session, with nothing for the owner to run. Work at the rethread folder's paths. Their yes is the request for these writes, and for nothing else.

1. **Save** each source they kept by the `converse` skill (*Sources*), first, so the entries can link it.
2. **Write the entries** they said yes to, as `AGENTS.md` *Writing entries* says, from step 2: their yes to the list is the yes it asks, so don't ask again. It takes the lock and the backup, writes exactly what they saw, and nothing is left waiting.
3. **Write** each next step as a new file in the `next/` of the project they chose, any project, opened today, as `AGENTS.md` *Next steps* says. A next step for rethread goes in `projects/rethread/next/`, once that project is there (*The rethread project* below). Then read each step's file name back: anything that links to it uses that name.
4. **Change** each README they kept a change to, in any project: a change from looking back over a project as the `converse` skill (*A project*) says, and a decision or a ticket's record for another project the same way. Take the lock and the backup once for these and the content changes in step 5 together, as *Writing entries* does.
5. **Change** each content file they kept a content change to, under the same lock and backup as step 4, taken here where step 4 had nothing to change: read it first and merge, and change only what they were shown.
6. **Tell the owner**, item by item, what was kept and where it went. Say which couldn't be saved, written or changed, and why, and that it is still only in this conversation.

Look before you say anything was kept, as the `converse` skill's *After writing* says.

## The rethread project

The first time a next step for rethread is kept in a rethread folder with no `projects/rethread/`, or one with no `INSTRUCTIONS.md` in it, set the project up before writing the step, by steps 2 and 3 of `prompts/adding-a-project.md` *In the rethread folder*, at the rethread folder's paths. Its declaration and purpose are fixed, so ask the owner nothing but account memory:

- `name: rethread`, `mounts: []`, `connectors: []` and `skills: []`.
- `description:` "What doing the work teaches about how rethread and its skills should work, kept as the owner's next steps."
- `account_memory:` ask the owner, in the words step 1 of that recipe gives, after their yes to the list and before writing anything for the project: the one thing asked then. Never default it. Where they don't answer, write neither the project nor its steps, and say those steps are still only in this conversation.
- *What this project is for*, in `INSTRUCTIONS.md`, and *What this is*, in `content/README.md`: "Steps about rethread itself: what sessions found, doing the work, about how rethread and its skills should work. Each says which skill it is about, and none holds a client's, a person's or another project's details. They stay in this rethread folder: nothing sends them to rethread's maintainer. Any other conversation belongs in another project." The README has no **Repo:** line.

Write each file as a new file only, with `mkdir -p projects/rethread/content` and then one shell command that can't overwrite, as a step's file is written (`set -o noclobber; cat > projects/rethread/INSTRUCTIONS.md <<'EOF'`, the text, then `EOF`). Never overwrite either file: where one is there, leave it as it is, as step 2 of the recipe says. The project's Cowork side is not part of closing: tell the owner it has no Cowork project yet, which steps don't need, and that they can add one later by the recipe's app steps (`prompts/adding-a-project.md` *In the Cowork desktop app*), or with the `new-project` skill.
