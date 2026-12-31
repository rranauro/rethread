# Rethread

Rethread lets each new conversation start from what you've already worked out, so you don't have to explain it again. It keeps plain files in one folder on your Mac, your rethread folder, organized by project: the sources you bring (links, transcripts, documents), saved as you gave them, what you settle, and next steps you can ask about project by project. What you work out is kept only on your yes to the exact words, asked once at the end of a conversation, and every claim kept says whether you decided it or a source said it, and when. It stays out of your other conversations unless you mention rethread, your rethread folder or one of its projects.

This plugin carries what does that: the skills every session uses, the shared rules they follow, and the house rules. The house rules are why the plugin can run code without asking: in a session working on your rethread folder, they check each change Claude is about to make to a file, and refuse one the folder's rules don't allow, such as editing a source you saved, and say why; anything else on your Mac is left alone. Rethread needs a Mac and the Claude desktop app; a phone reaches the folder only while the desktop app is open, and Windows isn't supported. Optional add-ons install beside it.

This file is for you, the owner. Nothing else in this folder needs reading: the rest is for Claude.

## Setting it up

Each step of setting up is told here, and only here: the rest of this plugin points to it.

1. **Install this plugin.** At claude.ai/plugins, add `rranauro/rethread` as a marketplace, with **Sync automatically** on, then install `rethread` from it, and it updates itself. Where the marketplace isn't offered, as in some managed builds of the Claude desktop app, install it from its zip: download the newest `rethread-<version>.zip` from github.com/rranauro/rethread/releases, then in Claude, Customize > Add > Upload plugin, and choose the zip as you downloaded it. Don't unzip it first: the upload takes the zip as it is. Safari unzips a download by itself while its "Open 'safe' files after downloading" setting is on, so turn that off and download it again, or use another browser. Its hooks are the house rules, which guard your rethread folder, so there is nothing else to install. If your account installed the old `house-rules` plugin, uninstall it at claude.ai/plugins, so the same hooks don't run twice.
2. **Make an empty folder named `rethread` in Finder**, wherever you like on your Mac. Another name of the form `rethread-<something>` works too (`rethread-studio`, say). Any other name isn't guarded by the house rules. It must hold nothing (Finder's own `.DS_Store` aside).
3. **Ask a Cowork session in the desktop app, with access to that folder, to "set up my rethread folder".** The plugin's `setup` skill marks the folder as your rethread folder with a `RETHREAD.md` at its top, and makes the folder's copy of the plugin's scripts. It refuses a folder named otherwise, one inside another rethread folder, and one that already holds files. A folder already set up is never set up again: it writes no second marker, and only makes the copy of the scripts if it is missing or out of date.
4. **Make Intake's project, on the desktop.** The `setup` skill offers to walk you through it in the Cowork app one step at a time, by the recipe, `rules/prompts/adding-a-project.md` beside this file, which has every screen and value, the order of the folders in Context and the memory setting among them. Make every project on the desktop. A project made on the phone never has your rethread folder. A project made in the Cowork app on the desktop and opened later on the phone, with the Mac awake, starts with no folder connected: the session asks for access to your rethread folder, and reaches it once you approve on the phone; if you decline, a new session asks again (checked on the phone on 2026-11-28).
5. **Setting up is done once the guard check is refused.** Running `touch -c wiki/house-rules-check.md` in your rethread folder should be refused by the house rules, naming the `rethread` plugin and its version. Setup runs it at its end, and the recipe's last step runs it again, in a new session of Intake. If it runs instead, the folder is in the wrong place or under another name, or the plugin isn't installed. If it still runs once those are right, or goes any other way, do what `hooks/README.md` *Installing them* says (beside this file). Setting up isn't done until it is refused.

## Choosing a model

rethread uses whichever model you pick when you start a conversation; it can't switch for you.

- **A quick, clear question:** "is this email worth saving, save this link, what have I kept on this?" Sonnet: fast, and lighter on your limit.
- **An open discussion that may wander:** thinking a problem through, weighing a source against what you already think, working out where a project stands. Opus: it follows a meandering thread better, and keeping what you concluded comes at the end.

## Which version you have

Ask any session "which version of rethread do you have?". The answer is the plugin's version.

The newest version is the one marked Latest on Rethread's Releases page, github.com/rranauro/rethread/releases.

## Updating it

Installed from the marketplace, it updates itself a few minutes after a new version is released, and a new session has it. There is nothing to do.

Installed by upload, it never updates itself, and nothing tells it a newer version exists. Compare your version with the newest on the Releases page now and then. To update, download the newer zip and upload it the same way, as in step 1. If Claude then shows two of it, or refuses the upload, remove the installed one and upload the newer zip again. Your rethread folder is never part of an update: what you saved stays as it is.

## More

The recipe, `rules/prompts/adding-a-project.md` beside this file, has the Cowork app's screens for making a project. The `rules/README.md` beside it says how Rethread works. In Rethread's repository, github.com/rranauro/rethread, `DEVELOPING.md` *The plugin* says more about installing and updating the plugin.
