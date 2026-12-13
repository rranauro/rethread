# Rethread

Rethread keeps your second brain: one folder on your Mac, your rethread folder, of what you save, settle and learn. You talk with Claude in Cowork, and what you agree is worth keeping is written into that folder, dated, so later sessions start from it. This plugin carries what does that: the skills every session uses, the shared rules they follow, and the house rules, which refuse what a session may not do to your rethread folder.

This file is for you, the owner. Nothing else in this folder needs reading: the rest is for Claude.

## Setting it up

1. **Install this plugin.** Where Claude offers the plugin marketplace you got it from, install `rethread` there, and it updates itself. Where it doesn't, as in some managed builds of the Claude desktop app, install it from its zip: in Claude, Customize > Add > Upload plugin, and choose the zip as you downloaded it, `rethread-<version>.zip`. Don't unzip it first: the upload takes the zip as it is. Safari unzips a download by itself while its "Open 'safe' files after downloading" setting is on, so turn that off and download it again, or use another browser.
2. **Make an empty folder named `rethread` in Finder**, wherever you like on your Mac. Another name of the form `rethread-<something>` works too (`rethread-studio`, say). Any other name isn't guarded by the house rules.
3. **Ask a Cowork session in the desktop app, with access to that folder, to "set up my rethread folder".** The plugin's `setup` skill does the rest: it marks the folder as your rethread folder, offers to walk you through making your first project in the app one step at a time, and ends with a check that the house rules guard the folder. Setting up isn't done until that check is refused, as it says it should be.

## Choosing a model

rethread uses whichever model you pick when you start a conversation; it can't switch for you.

- **A quick, clear question:** "is this email worth saving, save this link, what have I kept on this?" Sonnet: fast, and lighter on your limit.
- **An open discussion that may wander:** thinking a problem through, weighing a source against what you already think, working out where a project stands. Opus: it follows a meandering thread better, and keeping what you concluded comes at the end.

## Which version you have

Ask any session "which version of rethread do you have?". The answer is the plugin's version.

The newest version is the one marked Latest on the Releases page of the GitHub repository the zip came from.

## Updating it

Installed from the marketplace, it updates itself a few minutes after a new version is released, and a new session has it. There is nothing to do.

Installed by upload, it never updates itself, and nothing tells it a newer version exists. Compare your version with the newest on the Releases page now and then. To update, download the newer zip and upload it the same way, as in step 1. If Claude then shows two of it, or refuses the upload, remove the installed one and upload the newer zip again. Your rethread folder is never part of an update: what you saved stays as it is.

## More

The `rules/README.md` beside this file, *Setting up*, says more about each step. Where you can reach Rethread's repository, its `skills/README.md` *The plugin* says more about installing and updating the plugin.
