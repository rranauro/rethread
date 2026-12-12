---
name: close
description: Close a conversation by gathering what it hasn't kept yet (conclusions, learnings, next steps, rethread's own among them, changes to a project's README from examining it, and a distilled version of a source it discussed) into one list, and keeping what the owner says yes to. Use only in a session of the rethread folder, the owner's second brain (one whose instructions send it to the rethread folder's AGENTS.md, as a Cowork project's do, or the curate skill's in Claude Code), when the owner asks to close, wrap up or keep what came of the conversation, or to offer it, once in a conversation, as the talk winds down with something not kept or a choice to make.
---

# Close

How what came of a conversation gets kept in the rethread folder, the folder on the owner's Mac that the `save` skill's *Reach* finds ("the rethread folder" below): one list, one yes. Paths below are relative to it. `GLOSSARY.md` there says what each kind of thing is.

This is version 1.45.0.

**Where its rules are read from.** The shared rules this skill names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `rethread` plugin's copies, in its `rules/`, two folders up from this skill's folder, in Cowork on either host and in Claude Code alike. A path under `plugins/rethread/` is the plugin's own, beside `rules/`. Every other path below is the rethread folder's.

## Where this applies

**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.

- **In the rethread folder:** a session whose instructions send it to the rethread folder's `AGENTS.md`, as a Cowork project's do, and as the `curate` skill's do in Claude Code, with reach or not.
- **Anywhere else** (a Code session `curate` hasn't made a project's curator, a conversation outside the rethread folder's projects): don't close, and don't offer to. The owner can still have one thing saved there by naming the rethread folder or one of its projects, as the `save` skill's *Named from outside* says.

## When to close

When the owner asks, any number of times. Unasked, offer it when the talk winds down and there is something on the list, or a choice a project adds (below): one line, "Close this conversation?", at most once in a conversation, whatever they answer and however long it then goes on. Nothing else starts it. A conversation that is never closed needs nothing done about it: its sources are already saved, and the rest stays where it was said.

## The list

Look back over the whole conversation, not only its end, and gather what it hasn't kept. If part of it is no longer there for you to read, say the list may be missing some of it.

Put everything in one numbered list, in one message, each item marked as what it is and worded as it would be kept:

- conclusion: what the owner settled, in their words, with the reason if they gave one, and the project it would be saved under.
- learning: what a source claims that the owner took from it without settling, with whose claim it is and when it was said. Include only what they took up, not everything the source said.
- waiting: each conclusion and learning already waiting in `raw/` to be filed (`python3 scripts/filing waiting`), saved before this conversation or earlier in it, since filing takes them too. It is already saved, so only its filing is asked.
- next step for rethread: what doing the work in this conversation taught about how rethread or one of its skills should work, as a next step for the `rethread` project (`AGENTS.md` *Next steps*), which its maintainer takes up. Name the skill it is about by its own name, without a plugin's in front; where no skill covers that work, ask on the item which one it is for, which may be one not made yet, and where it is about rethread rather than one skill, say so. Word it with no client, personal or project details: where it can't be said without them, leave it out and say so. Show its heading and body as they will be written, with no more than the owner said or agreed to: anything you would add to it is its own item, a step of its own, for its own yes. Where the rethread folder has no `projects/rethread/INSTRUCTIONS.md`, say on the item that keeping it sets that project up (*The rethread project* below).
- next step: an action the conversation raised that the owner hasn't turned down, as *Next step* (`GLOSSARY.md`) says, in their words, even one they never committed to. A summary's closing suggestion counts. Name the project it would go to: it becomes a step only on their yes, kept as a file of its own in the `next/` of the project they choose, or, where none fits, where `AGENTS.md` *Next steps* says. One they said is done or dropped isn't on the list: it was closed when they said so.
- distilled source: each source this conversation discussed that is waiting in `raw/`, with its content (there or in what completes it), and hasn't been distilled, with the reason the owner saved it, which is what distilling cuts it down around. A source only read while examining wasn't discussed, unless the owner took it up.
- README change: for a project this conversation examined, the change to its README, as the `examine` skill (*A project*) words it.

**Show each conclusion, learning and waiting item with its proposed change** (`GLOSSARY.md` *Proposed change*), worked out by translate's *Propose* (`prompts/translate.md`) for the file as it would be saved, in filing order (`AGENTS.md` *Filing*). Where you can't run the scripts (`AGENTS.md` *Scripts*), say the items can't be filed in this session: they are saved and wait.

Say whether an item is a conclusion or a learning by what the owner did, not by how strong it sounds. Something they neither settled, nor took from a source, nor were taught by the work about how rethread runs is none of these, and is not on the list as one. Where you can't tell a conclusion from a learning, say so on that item, and go by their answer. Ask here, too, for anything the `save` skill or `prompts/distill.md` would ask them while writing, such as a source's reason or date, or whose claim a learning is. What they don't answer stays a visible gap, and a learning with no source is left out; nothing else is asked after their yes, but a changed item's proposed change (*The owner's answer*).

A project's own instructions may add a choice for the owner to make at close, such as which project the conversation belongs to. Put it in the same message as the list, and only once in a conversation: a later close goes by the answer they gave. Where there is one and the list is empty, the choice is still shown. An answer may need more from them, such as what setting up a new project asks: that is the one thing to ask after their yes, before you write anything that depends on it. Where they leave it unanswered, say what waits on it, keep the rest, and list what waited at the next close.

End by asking once: is this right to keep, and is there anything to strike? If there is nothing to list, and no choice to make, say so and stop.

## What isn't on it

- **What is already kept:** a conclusion or a learning already filed (one still waiting in `raw/` is listed as waiting, above), a step already kept, and a source already distilled. A source only saved can still be listed to be distilled.
- **What a project's README was given as it was settled** (`AGENTS.md` says what goes there and when). Don't ask about the README line again. A conclusion whose decision is already in that README may still be listed, for the wiki alone: say that the README has it. Filing leaves that line as it is, but for a reason it lacks.
- **What the owner turned down**, here or earlier in the conversation.
- **What an earlier close covered.** Where this conversation was closed before, list only what came up since then, and not a waiting item whose change the owner said no to in it, as `AGENTS.md` *Filing* says. A list shown with no reach, or one the owner never answered, closed nothing, so what was on it is still to be listed, and so is anything they kept that couldn't be written or distilled.

## With no reach

Reach is as the `save` skill says, and you look the same way before you ask the owner for anything: with the tools for the Mac there but no rethread folder, ask for access to it first.

Show the list all the same, then: "None of this is saved. It is still in this conversation." Don't ask for a yes, and claim nothing else: not that it will be kept later, or is remembered anywhere. File nothing, and put it nowhere else, such as Cowork's memory or an output file. When the owner asks again, look again from the start, and if reach is there, show the list afresh and ask.

## The owner's answer

Keep nothing without the owner's yes to the list. A yes from before they saw the list isn't one, and nor is silence or a change of subject. One yes covers everything they left on it, saving each item and filing its proposed change: don't ask again item by item.

- **Striking an item keeps the rest.** Keep every item they didn't strike, as it stands.
- **Where they change one** (its words, its kind, its project), keep it as they changed it. The proposed change they saw no longer holds for it, nor where a choice the project adds sends it somewhere other than shown: before filing it, show its new proposed change and ask their yes to that, the one thing asked after their yes to the list. Without that yes it stays saved and waiting, and holds back what overlaps it, as a no does.
- **A no to an item's change** ("keep it, but don't file it") keeps it saved and waiting, and filing holds back the later ones that overlap it, as `AGENTS.md` *Filing* says. Striking a waiting item is that, since it is saved already.
- **A no strikes everything.** Write nothing, and don't offer again. What was already waiting stays waiting.

## Keeping it

In this order, in this session, with nothing for the owner to run. Work at the rethread folder's paths. Their yes is the request for these writes and for the filing after them, and for nothing else.

1. **Distill** each source they kept, one at a time, by `prompts/distill.md`. First, so that what follows can cite the distilled source. If one can't be distilled, look where it was left, and go on with the rest. If the lock is refused, distill none of them, and go on to saving.
2. **Save** each conclusion and learning by the `save` skill, one file each, dated the day they settled or kept it. Save all of them before filing any.
3. **Write** each next step as a new file in the `next/` of the project they chose, any project, opened today, as `AGENTS.md` *Next steps* says. A next step for rethread goes in `projects/rethread/next/`, once that project is there (*The rethread project* below).
4. **File** what is now waiting, as `AGENTS.md` *Filing* says, writing the proposed changes they said yes to. Their yes to the list is the yes it asks, so don't ask again.
5. **Change** each README they kept a change to, in any project, as the `examine` skill (*A project*) says. After filing, which may have added a decision to it. Take the lock and the backup once for all of them. A change that rests on something that wasn't filed waits with it: say so.
6. **Tell the owner**, item by item, what was kept and where it went. Say which couldn't be distilled, saved, filed or changed, and why, and whether it is still waiting in `raw/` or only in this conversation.

Look before you say anything was kept, as the `save` skill says.

## The rethread project

The first time a next step for rethread is kept in a rethread folder with no `projects/rethread/`, or one with no `INSTRUCTIONS.md` in it, set the project up before writing the step, by steps 2 and 3 of `prompts/adding-a-project.md` *In the rethread folder*, at the rethread folder's paths. Its declaration and purpose are fixed, so ask the owner nothing but account memory:

- `name: rethread`, `mounts: []`, `connectors: []` and `skills: []`.
- `description:` "What doing the work teaches about how rethread and its skills should work, kept as next steps for its maintainer."
- `account_memory:` ask the owner, in the words step 1 of that recipe gives, after their yes to the list and before writing anything for the project: the one thing asked then. Never default it. Where they don't answer, write neither the project nor its steps, and say those steps are still only in this conversation.
- *What this project is for*, in `INSTRUCTIONS.md`, and *What this is*, in `content/README.md`: "Steps for rethread's maintainer: what sessions found, doing the work, about how rethread and its skills should work. Each says which skill it is about, and none holds a client's, a person's or another project's details. Its maintainer takes them up. Any other conversation belongs in another project." The README has no **Repo:** line.

Write each file as a new file only, with `mkdir -p projects/rethread/content` and then one shell command that can't overwrite, as a step's file is written (`set -o noclobber; cat > projects/rethread/INSTRUCTIONS.md <<'EOF'`, the text, then `EOF`). Never overwrite either file: where one is there, leave it as it is, as step 2 of the recipe says. The project's Cowork side is not part of closing: tell the owner it has no Cowork project yet, which steps don't need, and that they can add one later by the recipe's app steps (`prompts/adding-a-project.md` *In the Cowork desktop app*), or with the `new-project` skill.
