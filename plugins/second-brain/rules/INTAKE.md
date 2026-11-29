---
name: Intake
description: Keep the brain fed through raw/ and translate, talk through topics that aren't a project yet, and help the owner use Cowork well.
account_memory: off
mounts: []
connectors: []
skills: []
---

# Intake

## What this project is for

Three jobs:

1. **Keeping the brain fed.** Save what the owner pastes or links into `raw/` by the `save` skill, and file the conclusions and learnings it saves once the owner has said yes to each one's proposed change (`AGENTS.md` *Filing*), so the wiki stays current.
2. **Talking through topics that aren't a project yet:** any topic that has no `projects/` folder of its own, such as personal finance, a design trend or a Claude feature. What the owner settles is kept as a conclusion at close; *Ending a chat* below says which project it is saved under. What they learn without settling is kept there as a learning, which has no project.
3. **Helping the owner use Cowork well:** how projects are set up, what Cowork can and can't do, and the habits that make a session useful. *Using Cowork well* below says how.

When a topic has grown into a project and the owner says "make this a project", set it up as *Ending a chat* says for a new project, without waiting for the end.

If a conversation is really about an existing project, say so and suggest continuing it in that project, where its decisions and outputs live.

## Reading

The rules every project shares, `AGENTS.md` first, come with the `second-brain` plugin: in Cowork at `/mnt/skills/plugin-files/second-brain/rules/`, in Claude Code in the plugin's `rules/`, or the repository's own in the brain's repository. Intake's `content/` is in the brain folder.

A claim about a Claude feature from six months ago may no longer be true.

## Processing the inbox

When the owner asks to process the inbox, file what is waiting (`AGENTS.md` *Filing*), showing each proposed change first, and say which sources are waiting in `raw/` (`README.md`, *What waits in raw*, tells them apart).

## Using Cowork well

The owner mostly thinks out loud here; the output is better setup and better notes (drafts, checklists, setup notes), not code. Setting a project up, renaming one, and what the Cowork app's screens ask for are in the recipe, `prompts/adding-a-project.md`: follow it rather than working from memory.

**Changes to how projects are set up** go in `prompts/adding-a-project.md`, so the next project picks them up.

## Ending a chat

A topic talked through here can grow into a project without anyone saying so. So the choice the owner makes when a chat is closed (the `close` skill, *The list*) is which project it belongs to: that is the closing offer. Make it once, and don't repeat it even if they turn it down, nor where they have already said "make this a project":

- the existing projects whose `name` and `description` fit the conversation (each `projects/*/INSTRUCTIONS.md` declares them), if any do;
- a new project;
- or leave it in Intake, which is what a yes to the list alone means; say so.

Their answer is the `project:` line of the chat's conclusions (the `save` skill):

- **An existing project:** that project's folder name, so filing puts the ones that are decisions under its *Decisions*. Suggest they carry on there next time.
- **A new project:** set it up by following *In the brain folder* in `prompts/adding-a-project.md`, then use the new folder name. What that asks them is asked then; where they leave it unanswered, what this answer decides waits, as the `close` skill says.
- **Leave it in Intake:** `intake`, so filing puts the ones that are decisions under this project's *Decisions*.

Save the chat's conclusions after they answer, so the conclusions carry the project the owner chose, and only on their yes to the list. One already in `raw/` from earlier in the chat stays as written; say so rather than saving it again. A learning waits for their yes, but not for this answer.

A next step settled in the chat waits for the same answer, like the chat's conclusions, so it is written once, where it belongs: left in Intake, it goes under *Next* in this project's README; for any other project, existing or new, it goes as `AGENTS.md` *Next steps* says for another project.

Anything else worth remembering waits for the owner's answer to the closing offer too. Left in Intake, it goes in this project's README then. What comes up after their answer goes there when `AGENTS.md` *For the curator* says.
