---
name: make-video
description: Make a video of any kind on any topic (an explainer or a tutorial, with voice or with music only), from settling what it is, through script, music, stills, a scripted build and review, to publishing. Use in a session of the rethread folder (one whose instructions send it to the rethread folder's AGENTS.md, as a Cowork project's do, or the curate skill's in Claude Code) when the owner wants to start a video or go on with one. In any other session, use it only when the owner names the rethread folder ("rethread" or "the rethread folder").
---

# Make a video

Takes one video from an idea to a published cut. This is the method, learned by making videos and kept in the rethread folder, the folder on the owner's Mac that the `converse` skill's *Reach* finds ("the rethread folder" below). The project a video is for supplies its audience, brand and facts. Paths below are relative to the rethread folder.

This is version 1.7.0.

**Where its rules are read from.** This skill is an add-on (`README.md` *Add-ons*), a plugin of its own beside Rethread: it carries no rules, and borrows Rethread's, which this session has already read. The shared rules it names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `rethread` plugin's copies, in the `rules/` beside the `skills/` folder that holds the `rethread` plugin's `read-first` skill, in Cowork on either host and in Claude Code alike: where `read-first` read them at the start of a Cowork session, or `curate` when it made this Claude Code session a project's curator. The scripts it names are the rethread folder's, as for any skill, and Rethread's house rules guard the rethread folder in this session as in any other. Every other path below is the rethread folder's.

## Needs Rethread

This skill needs Rethread, the `rethread` plugin, installed beside it. Before anything else, check that this session carries the `rethread` plugin's `read-first` skill, in Cowork on either host and in Claude Code alike. Where they aren't, tell the owner: "Making a video needs Rethread, the plugin that keeps your rethread folder. Install it from the same marketplace as this one, then start a new session." Then do nothing else: read nothing, write nothing, and make no part of the video.

## Where this applies

**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.

- **In the rethread folder:** a session whose instructions send it to the rethread folder's `AGENTS.md`, as a Cowork project's do, and as the `curate` skill's do in Claude Code, with reach or not. Any project will do. Where the session has no project of its own, ask the owner which one the video is for.
- **Anywhere else** (a Code session `curate` hasn't made a project's curator, a conversation outside the rethread folder's projects): don't use this, and don't offer to, unless the owner names the rethread folder. When they do, take the audience, the brand and the facts from them and from what they point to. Read nothing of the rethread folder's, and write nothing to it but what they ask for by the `converse` skill.

## Reach

Reach is as the `converse` skill says, and you look the same way before you ask the owner for anything: with the tools for the Mac there but no rethread folder, ask for access to it first.

With no reach, the method here still holds. Say what you are without before you start: "I couldn't read the project's README, so this is without it." Then ask the owner for what it would have said. Put nothing in its place, such as Cowork's memory or your own knowledge. What you make stays in the conversation: say that it isn't saved, and put it in the project when reach is back.

## Settle first

Settle these with the owner before anything is written. Ask only for what the conversation hasn't already said.

- **Kind**: an explainer, a tutorial, or something else. An explainer may be an overview of a whole product or cover one idea.
- **Sound**: music only, with the words on screen, or a voice.
- **Audience**: one per video. Two audiences are two videos.
- **The one thing** a viewer should leave knowing. If it takes two sentences, it is two videos. Write it as the answer you want when a viewer is asked what they just watched: every card, and then the cut, is checked against it.

The kind and the sound together are the video's format. Before going on, tell the owner whether it has been made, as *Formats* says.

## What the project supplies

Read what you haven't read in this conversation of the project's `INSTRUCTIONS.md` and `content/README.md`, and whatever its README points to for who the audience is, how the brand looks and sounds, what is true, and what earlier videos of its own need or taught. Take all of that from there, another project's file included where this one points to it, and none of it from a project this one doesn't point to. What it doesn't say, ask the owner.

Where what a project wrote earlier about making videos, or a wiki entry on it, disagrees with this skill about the method, follow this skill. Where the project says what its own videos need, follow the project.

## Formats

- **Made:** an explainer with music and no voice: a product overview of about a minute, through several cuts (2026-11-07 to 2026-11-20). What *Stages* says comes from it, but for *References* and *Edit plan*, which are untried.
- **Not made:** every other one: an explainer of another kind or length, an explainer with a voice, a tutorial with either sound, a use case. Nobody has made one. Say so to the owner. Use the stages that carry over, work out the rest with the owner, and label each part you work out as untried wherever you write it. Never give a guess, or general advice, as what was learned here. How to write for a voice, record one or cut to one is not known here, and nor is how to show a task step by step. The one thing settled in advance for a tutorial, and itself untried, is that it covers one feature and names it.

## Stages

Keep this order: the work went well once it did. Each stage ends with the owner's OK before the next begins. Where the owner brings a video that is partly made, start from the stage it is in.

What is marked *music only* isn't known to hold with a voice, and nothing here has been tried on a tutorial.

*References* and *Edit plan* were added later and are untried: no video has been made with either. Say so to the owner when you reach one, and label what comes of it as untried wherever you write it. Either can be passed over: *References* when the owner skips it, *Edit plan* when they recorded no footage.

### Script

The words come first, and the pictures are cut to them. *Music only:* the text and the music carry the video, and the footage only has to support them.

- *Music only:* on-screen text cards, one idea per card. Two ideas need two frames and two lines of text, or one of them goes.
- Plain words, with no jargon.
- Show the thing rather than naming it. In an overview, features stay unnamed, and each gets a video of its own.
- Take the closing line, the call to action and any small line word for word from the page the video will sit on, read now rather than from memory. If there is no such page, settle them with the owner. Where that page's own headline is on screen, don't lay the same words over it.
- Show the real mechanism. A shortcut that makes a better demo tells a false story, and the true one is usually simpler and more convincing.
- For a problem and its fix, put both on the same object, and open on the "before" screen that the change later starts from, so the viewer doesn't have to connect them.
- One dramatic reveal makes the contrast the point. To say "lots of choice", show many quick changes instead, each cut on the beat.
- A general claim about AI could be any chatbot's. Name what is particular, and end on an outcome only this gives.
- If there is a demo persona, every frame belongs to it. A beautiful picture that isn't theirs reads as an unrelated pause.
- Where the audience makes things for a living, credit the people whose work is shown, on screen. With a demo persona it is honest, too.

Save it in the project's `content/`, as `<video>-script.md`. Outside the rethread folder, put it where the owner says.

### References

*Untried.* Offer this before the music and the shot list, since a pace worth borrowing bears on both: would the owner like to name two or three videos whose editing they like, for this one to borrow from? They can skip it. If they do, go on to *Music* and don't ask again for this video.

- Study how each one is edited, not what it says: how long shots are held and where the cuts fall, how the pace changes, how captions look and come in, zooms and other moves, and the transitions.
- A link the owner gives here is still saved as the `converse` skill says, but don't ask for its transcript: this step doesn't need one.
- Watch with whatever tool for watching video the session has. Where the tool sends the video to another service, say so first, and wait for the owner's yes if the video isn't public.
- Know what the tool showed you. Frames taken every so often miss cuts between them, and don't show how a move or a transition runs; a transcript shows nothing of the picture. Look closer at a short stretch where the tool can.
- For each video, tell the owner what you saw, with its times, and what you could not see or hear. Never fill a gap with a guess, or with what videos of that kind usually do. If another model did the watching, say that these are its observations.
- **With no tool for watching video,** say so, and don't judge the editing from a title, a description, a transcript or memory. Offer the owner three ways on: install such a tool and come back to this step, describe what they like or give you screenshots of it, or skip the step. Write down what they describe as their words, not as something you saw.
- Borrow pacing and technique only, never another video's footage, words or music, and nothing that would pass for its brand.
- Agree with the owner, one by one, which to borrow and which to leave. Where a choice goes against something this skill says, such as a live zoom where *Shot list* has a hard cut, say what was learned and let them choose. What they choose holds for this video.

Save it in the project's `content/`, as `<video>-references.md`: each video's title and link, what was seen and what couldn't be, and the choices, each with where in this video it applies. The shot list and the build follow those choices: read the file before each, and name the choice a shot uses in the shot list. Outside the rethread folder, put it where the owner says.

### Music

- *Music only:* choose the track before editing, because every cut lands on its beat.
- For an explainer, choose a steady, light one that sits underneath. Too dramatic a track becomes part of the story.
- Measure it rather than judging by ear: the tempo and the first beat, and any pause a cut is to land on (`ffmpeg -af silencedetect`). A short numpy script (onsets and a comb filter) is enough for the beat.
- *Music only:* cut the track to the script and fade it, rather than bending the script to the track's length. About three seconds of fade worked.
- Where two tracks are in the running, build the same picture on both, and choose by ear.
- Read the licence before publishing. A personal or creator plan may not cover a company's own site, accounts or promotion (Epidemic Sound's Creator plan doesn't, read 2026-11-07).

### Shot list

Stills carry a short overview better than moving screen captures, which try to do too much and fight the text.

- Where the owner chose things to borrow (*References*), follow them, and say on each shot which one it uses.
- *Music only:* one still per card, and at most two screens per caption. Four screens under one line was the hardest part to follow.
- Name each file by its shot number and what it shows (`03-the-editor.png`), so that they sort in script order.
- Change one thing at a time. When a caption changes and the picture moves together, the viewer is reading and looking at once and loses the story.
- To show a detail, use a hard cut to a still close-up, not a live zoom: the same detail, with no motion to track.
- Keep a move only where the motion itself says something, as a sweep across many of a thing says "lots to choose from". A hard cut on a beat can carry more than any animation.
- For a before and after on one screen, frame both the same and crossfade, so that the only thing that changes is the thing that changed. Other joins are crossfades or cuts.
- Mark which shots the build makes rather than captures: grids, before-and-afters, the end card, and whatever would look like the page the video sits on, which adds no contrast there. Use the product's own assets where it has them.
- Mark what must be mocked because it would show another company's product. A mock-up (a chat window, a browser, a link card) can be drawn in the build with Pillow, or as a small HTML page.
- Stock photos: read the licence, and even where it is free for commercial use with no credit asked (Unsplash's is, checked 2026-11-07, except that images through its API must be credited) avoid recognizable people, logos, and photos of other people's artworks.

### Capture

Give the owner a checklist of what to capture, shot by shot:

- Chrome DevTools (Cmd+Option+I), device mode (Cmd+Shift+M), Responsive at 1920×1080, with a device pixel ratio of 2 (added from the device toolbar's ⋮ menu), then Cmd+Shift+P → "Capture screenshot", not "full size". Every still comes out 3840×2160 with no browser chrome, with room for a close-up. Not Cmd+Shift+3 or 5. The settings stay from page to page.
- Scroll the section into view and let every image load first. Half-loaded pictures show up in frames.
- Where a page's design has just changed, scroll all of it before capturing: placeholder text can come with the change.
- Colorful, high-contrast images for anything small. A pale one reads as a grey box.
- Small text on a screen is made readable by framing, not by explaining: frame the shot close from the start (1.9× to 2.4× worked on the one shot made this way; above 2×, a 3840×2160 capture is enlarged at 1080p).
- Call what is on screen by the name viewers see, never by an ID, since IDs change.
- Dates in captures age. A stale and a fresh pair need an obviously past year for the stale one, and the day the fresh one must be captured again written down.

### Edit plan

*Untried.* Only for footage the owner recorded, such as themselves talking or their screen. Show them a plan of the edit, and render nothing, not even one shot's clip, until they OK it.

- Work from the recording itself: a transcript with times for what is said, `ffmpeg -af silencedetect` for the pauses, and frames for what is on screen. Say what you couldn't see or hear, and don't guess at it. Where a tool would send the recording to another service, ask the owner first.
- List, in order, each stretch to keep and each to cut, with its start and end times, what is said or shown there, and why.
- **Retakes:** put the takes of the same line together, say which you would keep and why, and let the owner choose.
- **Pauses:** list each one to cut or shorten, and how much of it stays. Leave one that lets a point land.
- Say where captions, zooms, stills and transitions go, following the shot list and what was chosen in *References*.
- Give the length before and after.

Save it in the project's `content/`, as `<video>-edit-plan.md`, with the owner's OK and its date. Outside the rethread folder, put it where the owner says. If the plan changes after that, show the change and get their OK again before rendering it. The recording itself is never changed: cuts are made in the build.

### Build

- Follow the choices in *References*, and for footage the owner recorded, render only from an edit plan they have OK'd.
- A scripted ffmpeg build turns stills, text and music into a cut in about a minute, so another try is cheap, and nobody has to learn a video editor. Extend the project's latest one if it has one.
- Media never goes into the rethread folder, whose backups copy everything in it on every run. Put stills, music and cuts where the project keeps its media, or outside the rethread folder in a place agreed with the owner.
- Let each picture land first. Bring its caption in a beat later, on a frame that isn't moving. Move only after a hold of about 1.5 seconds (three beats), eased (smoothstep), and no further than 1.05×, but for the rare move that says something itself.
- Don't slide captions in. Small motions add up.
- Captions are part of the design: styled in the video's own palette, and low enough to clear what the picture is about. A plain black box looked crude. Where a caption covers buttons on one shot, reframe that still toward what matters and let the buttons fall off the bottom, rather than moving the caption for one shot.
- Cover-crop every still to 16:9, with an anchor of its own for any shot whose important part sits at an edge. Captures come in mixed sizes.
- Anything not captured yet falls back to a placeholder or the last cut's still, so the timing can be checked against the music before the owner captures anything again.
- Render each shot to its own cached clip, then join them at 1080p. One graph with twenty 4K inputs died silently.
- Where the session's shell kills background jobs as a call ends, as it did where this was learned, a long render must finish inside one call.

### Review

- Before calling a cut done, put a frame at every card into a contact sheet and look at each one yourself: captions clear of buttons, text readable, no half-loaded images. It finds problems faster than watching.
- Then hand the owner the cut, and test it with one question: can a viewer say what they just watched? Check every card against the answer settled at the start.

### Publish

- Render one high-quality master (CRF 16, veryfast), and encode the web and mobile files from it in separate steps. A slow-preset join of the whole graph didn't fit in one shell call.
- Compare compression levels at 1:1 before choosing. For stills with push-ins, CRF 26 looked the same as the master at half the size of CRF 21 (12 MB for 68 seconds at 1080p).
- Give it a poster image of its own, not the first frame or any other. The poster has no caption, so check it for an empty band where one would be, and centre what is in it.
- The credit line the music's licence asks for, and any other credits the video owes.
- A description with nothing private in it, and nothing private in a frame: no client or prospect names, prices still undecided, or strategy.

## After the video

What making it taught about how this skill should work is kept as a next step for the `rethread` project, with the owner's yes: the `close` skill lists it, and it stays in the owner's rethread folder (`AGENTS.md` *Next steps*). Outside the rethread folder there is no close, so nothing is kept there. Add it nowhere else. What only this video, its project or its client needs stays in that project's `content/`, and never comes into this skill.
