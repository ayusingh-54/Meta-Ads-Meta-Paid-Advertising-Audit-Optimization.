# Image Generation Providers

<!-- Updated: 2026-04-01 -->
<!-- Used by: meta-generate, meta-photoshoot, meta-visual-designer agent -->

## Default Path: bundled `scripts/generate_image.py`

Image generation runs on the bundled script `scripts/generate_image.py`. It talks
directly to a pluggable image provider — **Gemini by default** — using a provider
API key, so there is nothing extra to install beyond the Python dependencies.

### Prerequisites
- A provider API key set in the environment (default: `GOOGLE_API_KEY` for Gemini)
- Optional: `ADS_IMAGE_PROVIDER` to pick a provider (`gemini` | `openai` | `stability` | `replicate`)
- Python deps from `requirements.txt` (uncomment the client for your provider)

### Usage

```bash
# Single image
python3 scripts/generate_image.py "prompt text" --ratio 9:16 --output ad.png

# Pick a provider explicitly
python3 scripts/generate_image.py "prompt text" --ratio 16:9 --provider gemini --output ad.png

# Batch from a JSON job list
python3 scripts/generate_image.py --batch prompts.json --output-dir ./ad-assets/

# With a brand reference image for style transfer
python3 scripts/generate_image.py "prompt" --ratio 4:5 --reference-image ./brand-screenshots/homepage_desktop.png
```

If the required API key is missing, the script prints setup instructions and exits —
it never fails silently.

### Image Modes for Ad Creative

A creative "image mode" is a style intent the visual-designer maps into the prompt.
Pick the mode that matches the placement and concept:

| Mode | Use For | Meta Placement |
|------|---------|----------------|
| Product | E-commerce packshots, product ads | Feed, Advantage+ Shopping / catalog (DPA) |
| Editorial | Brand awareness, lifestyle campaigns | Feed, Reels |
| Cinema | Dramatic storytelling, video thumbnails | Reels, Stories |
| Portrait | People-centric ads, testimonials | Feed, Reels (UGC) |
| UI/Web | App install ads, SaaS screenshots | Advantage+ App, Feed |
| Logo | Brand identity assets | All placements |
| Landscape | Environment, travel, real estate | Feed, right column |
| Infographic | Data-driven ads, comparison charts | Feed, carousel |
| Abstract | Background textures, patterns | All (supporting assets) |

### 5-Component Prompt Formula

The visual-designer constructs optimized prompts using:
1. [SUBJECT]: Physical details, appearance, material
2. [ACTION]: What it's doing, pose, state
3. [LOCATION/CONTEXT]: Where, when, atmosphere
4. [COMPOSITION]: Camera angle, framing, perspective
5. [STYLE]: Camera/lens specs, lighting, brand voice mapped attributes

Visual-designer agent builds these components from campaign brief + brand profile.

### Pricing (Gemini)

| Resolution | Cost/Image | Use Case |
|------------|-----------|----------|
| 512px | $0.020 | Quick drafts, concepts |
| 1K | $0.039 | Standard web assets |
| 2K (recommended) | $0.078 | Quality ad creatives |
| 4K | $0.156 | Print, hero images |
| Batch API | 50% off | Bulk campaign generation |

### Aspect Ratios (14 supported)

| Ratio | Dimensions | Meta Placement |
|-------|-----------|----------------|
| 4:5 | 1080x1350 | Feed (preferred) |
| 1:1 | 1080x1080 | Feed, Carousel |
| 9:16 | 1080x1920 | Reels, Stories |
| 1.91:1 | 1200x628 | Right column / link preview |
| 16:9 | 1920x1080 | In-stream video |

Note: Gemini does not natively support 1.91:1. Generate 16:9 and crop to 1200x628 for the Meta right-column / link-preview placement.

### Brand Style Injection

Instead of a stored preset, pass brand style inline per generation: pull `colors`,
`style`, and `mood` from `brand-profile.json` and append them to the `[STYLE]`
component of the prompt. Optionally pass `--reference-image` pointing at a brand
screenshot for stronger style transfer.

---

## Providers

Select any provider with `ADS_IMAGE_PROVIDER`; each needs its own API key.

### Gemini (default)
- Env: `GOOGLE_API_KEY`
- Model: `gemini-3.1-flash-image-preview` (auto-upgrades to Nano Banana 2 for style transfer)

### OpenAI (gpt-image-1)
- Env: `OPENAI_API_KEY`
- Price: ~$0.040/image (1024x1024), ~$0.060 (1024x1536)
- Package: `openai>=1.75.0`

### Stability AI (stable-diffusion-3.5-large)
- Env: `STABILITY_API_KEY`
- Price: ~$0.065/image flat
- Package: `stability-sdk>=0.8.4`

### Replicate (FLUX.1 Pro)
- Env: `REPLICATE_API_TOKEN`
- Price: ~$0.055/image
- Package: `replicate>=1.0.4`

---

## Error Reference

| Error | Cause | Fix |
|-------|-------|-----|
| Missing API key | Provider key env var not set | Set `GOOGLE_API_KEY` (or the provider's key) |
| IMAGE_SAFETY | Safety filter triggered | Rephrase; use abstraction or artistic framing |
| 429 Too Many Requests | Rate limit | Retry with backoff; reduce batch size |
| FAILED_PRECONDITION | Billing not enabled | Enable billing in Google AI Studio |

### Rate Limits (Gemini)

| Tier | RPM | Daily Images |
|------|-----|-------------|
| Free | 5-15 | 20-500 |
| Tier 1 (<$250 spend) | 150 | 1,500 |
| Tier 2 (>$250 spend) | 1,000+ | Unlimited |
