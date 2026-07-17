---
name: meta-generate
description: "AI image generation for paid ad creatives. Reads campaign-brief.md and brand-profile.json to produce platform-sized ad images using the bundled image-generation script (Gemini/OpenAI/Stability/Replicate via API key). Triggers on: generate ads, create images, make ad creatives, generate visuals, create ad images, generate campaign images, make the images, generate from brief."
user-invokable: true
tested_date: 2026-05-17
tested_with: claude-code v2.x
---

# Ads Generate: AI Ad Image Generator

Generates platform-sized ad creative images from your campaign brief and brand
profile. Uses the bundled `scripts/generate_image.py` (Gemini by default) as the
image generation provider.

## Quick Reference

| Command | What it does |
|---------|-------------|
| `/meta-ads generate` | Generate all images from campaign-brief.md |
| `/meta-ads generate --placement reels` | Generate one Meta placement only |
| `/meta-ads generate --prompt "text" --ratio 9:16` | Standalone generation without brief |

## Environment Setup

**Required before running:**

- An image provider API key in the environment (default: `GOOGLE_API_KEY` for Gemini)
- Optional: `ADS_IMAGE_PROVIDER` to choose a provider (gemini | openai | stability | replicate)
- Python deps installed (`pip install -r requirements.txt`)

If no provider API key is set, this skill will display setup instructions
and stop. It will never fail silently.

Provider options: Gemini (default), OpenAI gpt-image-1 ($0.040/image), Stability SD 3.5 ($0.065), or Replicate FLUX.1 Pro ($0.055). Configure via the ADS_IMAGE_PROVIDER env var.

## Process

### Step 1: Verify the image provider

Verify an image provider API key is set (e.g. `GOOGLE_API_KEY`). If none is set,
display setup instructions and exit.

### Step 2: Locate Source Files

Check for:
- `campaign-brief.md` → primary source for prompts and dimensions
- `brand-profile.json` → brand color/style injection (optional but recommended)

**If campaign-brief.md is found**: Use `## Image Generation Briefs` section as the
generation job list.

**If no campaign-brief.md**: Enter standalone mode (Step 2b).

#### Step 2b: Standalone Mode

Ask the user:
1. Generation prompt (what should the image show?)
2. Target platform (to set correct dimensions)
3. Output filename (optional)

Then skip to Step 5.

### Step 3: Read Provider Config

Load `~/.claude/skills/meta-ads/references/image-providers.md` to confirm:
- Active provider pricing (show user the cost estimate)
- Rate limits for current tier
- Batch API availability

### Step 4: Read Platform Specs

For each platform in the campaign brief, load the relevant spec reference:
- `~/.claude/skills/meta-ads/references/meta-creative-specs.md`

### Step 5: Prepare Generation Config

Extract brand colors, style, and mood from brand-profile.json to inject into each
prompt's [STYLE] component (see image-providers.md → Brand Style Injection).

Select the image mode based on campaign brief content:
- **Product**: e-commerce, packshots
- **Editorial**: brand awareness, lifestyle
- **Cinema**: video thumbnails, dramatic
- **UI/Web**: app install, SaaS
- **Portrait**: testimonials, people

### Step 6: Spawn Visual Designer Agent

Spawn the `visual-designer` agent using the Task tool with `context: fork`,
passing the selected image mode and brand style.

The agent will:
- Parse the image generation briefs from campaign-brief.md
- Inject brand colors and mood from brand-profile.json
- Use `scripts/generate_image.py` with the configured image mode for each asset
- Save to `./ad-assets/[platform]/[concept]/` directory structure
- Write `generation-manifest.json`

### Step 7: Validate with Format Adapter

After the visual-designer completes, spawn the `format-adapter` agent
with `context: fork` to validate dimensions and report missing formats.

### Step 8: Quality Gate

Use Claude vision to assess each generated image against the brief (score 1 to 10
on brand alignment, composition, platform fit). If any image scores below 6,
regenerate once with an adjusted prompt.

Quality Gate Rubric:
- 9-10: Professional quality, brand-aligned, platform-optimized, no issues
- 7-8: Good quality, minor composition or brand alignment improvements possible
- 5-6: Acceptable but needs regeneration. Text readability issues, poor composition, or brand mismatch
- Below 5: Reject. Regenerate with adjusted prompt

### Step 9: Aggregate Costs

Sum the per-image cost estimates (from the provider pricing in image-providers.md)
across all generated assets and include total creative spend in generation-manifest.json.

### Step 10: Report Results

Present a summary:
```
Generation complete:

  Generated assets:
    ✓ ./ad-assets/meta/concept-1/feed-1080x1350.png
    ✓ ./ad-assets/meta/concept-1/reels-1080x1920.png
    ✗ ./ad-assets/meta/concept-1/right-col-1200x628.png [error reason]

  Format validation: See format-report.md

  Cost: $[N] total creative spend (estimated from provider pricing)

  Next steps:
    1. Review assets in ./ad-assets/
    2. Check format-report.md for any missing formats
    3. Upload to your ad platform managers
```

## Cost Transparency

Before generating, estimate and show the cost:
- Count the number of image briefs in campaign-brief.md
- Show estimated cost based on provider pricing tiers
- If >$1.00, ask for confirmation before proceeding

## Standalone Mode (No campaign-brief.md)

When running without a campaign brief:

```
Placement target → dimensions used:
  meta-feed        → 1080×1350 (4:5)
  meta-feed-square → 1080×1080 (1:1)
  meta-reels       → 1080×1920 (9:16)
  meta-stories     → 1080×1920 (9:16)
  meta-carousel    → 1080×1080 (1:1) per card
  meta-right-col   → 1200×628 (1.91:1)
```

Run `python3 scripts/generate_image.py "<prompt>" --ratio <ratio> --output <file>`
directly with the specified prompt and aspect ratio.

## Reference Files

- `~/.claude/skills/meta-ads/references/image-providers.md`: provider config, pricing, limits
- `~/.claude/skills/meta-ads/references/[platform]-creative-specs.md`: per-platform specs
- `~/.claude/skills/meta-ads/references/brand-dna-template.md`: brand injection schema
