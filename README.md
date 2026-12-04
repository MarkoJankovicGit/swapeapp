# Swap · demo app

*Swap your scroll. Same thumb, something sticks.*

A clickable iOS demo of Swap: a vertical feed of 30–60 second ideas from good books, with the same thumb motion as TikTok. Each idea ends with one small action for today and comes back as a one-tap question after 1, 3 and 7 days.

Built for InnovNation Competition Serbia 2026. Demo only: no server, no real payments, made-up progress data.

## Run it

Needs Xcode 27 and the iOS 26 simulator.

1. Open `SwapApp.xcodeproj`.
2. Pick an iPhone simulator and press Run.

There are no dependencies. Long press **TODAY** in the tab bar to open the demo menu (show the offer, reset today's reviews, restart onboarding).

## What is in the demo

| Area | Screens |
|---|---|
| Onboarding | Welcome, goal, three topics, scroll time, gesture hints |
| Feed | Video with narration, music and word-by-word captions; swipe up/down for next/previous, right to go deeper into the book, left (or the format button) for Watch / Listen / Read; tap to pause |
| After an idea | Try it today, idea complete |
| Recall | Questions on day 1, 3 and 7, "Kept" |
| Today | Reviews for today, evening check-in, your week, journal |
| Library | Topics, topic page, book page, series, saved, search |
| You | Topics, notifications, appearance (Paper / Ink), account, subscription with one-tap cancel, trial offer |

## Structure

```
App/
  Brand/        colors, fonts, highlighter, buttons and shared components
  Model/        demo content, app state, narration player
  Onboarding/  Feed/  Recall/  Today/  Library/  Profile/
  Mark/         the guide character (images from the asset catalog, vector fallback)
  Resources/    ideas-text.json (scripts and Read articles), audio/ (narration + word timings), music.mp3
  Assets.xcassets   app icon, Mark poses, Read illustrations
tools/          scripts that made the assets (see below)
Mocks/          the design boards the app follows
PLAN.md         the demo build plan
```

## How the assets were made

- **Illustrations, Mark and the icon:** kie.ai (GPT Image 2). One generation is one sheet with several items, cut into separate images with `tools/crop-sheet.swift`. Prompts are in `tools/prompts/`.
- **Narration:** ElevenLabs with word timestamps, `tools/voice.py`.
- **Music:** kie.ai (Suno), one instrumental loop.

API keys are never stored in this repo. `tools/kie-generate.sh` reads `KIE_API_KEY` from a local `.env` (ignored by git); `tools/voice.py` reads `ELEVENLABS_API_KEY` from a local env file.

## Content note

Ideas are retold in our own words, with the source book named. No quotes, no cover art.
