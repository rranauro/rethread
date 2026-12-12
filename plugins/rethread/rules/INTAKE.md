---
name: Intake
description: Keep the rethread folder fed through raw/ and the wiki, talk through topics that aren't a project yet, and help the owner use Cowork well.
account_memory: off
mounts: []
connectors: []
skills: []
---

# Intake

## What this project is for

Three jobs:

1. **Keeping the rethread folder fed.** Save what the owner pastes or links into `raw/` as they bring it, by the `converse` skill, and keep what they settle or take from it in the wiki at close (`AGENTS.md` *Writing entries*), so the wiki stays current.
2. **Talking through topics that aren't a project yet:** any topic that has no `projects/` folder of its own, such as personal finance, a design trend or a Claude feature. What the owner settles, and what they take from a source without settling it, is kept at close as claims in the entries it bears on, which belong to no project; *Ending a chat* below says which project's README gets a decision.
3. **Helping the owner use Cowork well:** how projects are set up, what Cowork can and can't do, and the habits that make a session useful. *Using Cowork well* below says how.

When a topic has grown into a project and the owner says "make this a project", set it up as *Ending a chat* says for a new project, without waiting for the end.

If a conversation is really about an existing project, say so and suggest continuing it in that project, where its decisions and outputs live.

## Reading

The rules every project shares, `AGENTS.md` first, come with the `rethread` plugin, in its `rules/`: in Cowork, on either host, where the `read-first` skill read them, in Claude Code where the `curate` skill did, or the repository's own in rethread's repository. Intake's `content/` is in the rethread folder.

A claim about a Claude feature from six months ago may no longer be true.

## Processing the inbox

When the owner asks to process the inbox, list the sources saved in `raw/` (`README.md` *What raw holds*), and offer to talk one through (the `converse` skill): what they take from it is kept at close.

## Using Cowork well

The owner mostly thinks out loud here; the output is better setup and better notes (drafts, checklists, setup notes), not code. Setting a project up, renaming one, and what the Cowork app's screens ask for are in the recipe, `prompts/adding-a-project.md`: follow it rather than working from memory.

**Changes to how projects are set up** go in `prompts/adding-a-project.md`, so the next project picks them up.

## Ending a chat

A topic talked through here can grow into a project without anyone saying so. So the choice the owner makes when a chat is closed (the `close` skill, *The list*) is which project it belongs to: that is the closing offer. Make it once, and don't repeat it even if they turn it down, nor where they have already said "make this a project":

- the existing projects whose `name` and `description` fit the conversation (each `projects/*/INSTRUCTIONS.md` declares them), if any do;
- a new project;
- or leave it in Intake, which is what a yes to the list alone means; say so.

Their answer says which project's README gets the chat's decisions, under its *Decisions* (`WIKI.md` *Tagging claims*). The entries the chat keeps are the same whatever they answer.

- **An existing project:** that project's folder name. Suggest they carry on there next time.
- **A new project:** set it up by following *In the rethread folder* in `prompts/adding-a-project.md`, then use the new folder name. What that asks them is asked then; where they leave it unanswered, what this answer decides waits, as the `close` skill says.
- **Leave it in Intake:** `intake`, this project's own README.

Write the chat's decisions after they answer, so they land in the project the owner chose, and only on their yes to the list: in this project's README as `AGENTS.md` *For the curator* says, and in another's as a README change at close. The chat's entries wait for their yes, but not for this answer.

A next step settled in the chat waits for the same answer, like the chat's decisions, so it is written once, where it belongs: left in Intake, it goes to `projects/intake/next/`; for any other project, existing or new, to that project's `next/`, as `AGENTS.md` *Next steps* says.

Anything else worth remembering waits for the owner's answer to the closing offer too. Left in Intake, it goes in this project's README then. What comes up after their answer goes there when `AGENTS.md` *For the curator* says.
