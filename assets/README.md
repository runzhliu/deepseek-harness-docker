# README screenshots

The Web, browser, and market screenshots show DSH `0.3.0-alpha.1` in Light mode (the Super Agent screenshot remains from `0.2.3-alpha.3`). Each capture used a disposable container with an empty workspace and no configured model.

| Screenshot | Image variant | What it shows |
| --- | --- | --- |
| `deepseek-harness-web.png` | Market | New session in the demo workspace |
| `browser-desktop-webui.png` | Market | Container Chromium displaying the upstream 0.3.0-alpha.1 release inside the noVNC panel |
| `plugin-market-webui.png` | Market | Plugin discovery and compatibility information |
| `deepseek-harness-superagent.png` | Super Agent | The initial overview with processing paused |

The Web, browser and market screenshots were captured at 1440 × 900 ([GitHub Actions run 48895309118](https://github.com/runzhliu/deepseek-harness-docker/actions/runs/48895309118)). The Super Agent screenshot was captured at 1440 × 1000 ([GitHub Actions run 46268921749](https://github.com/runzhliu/deepseek-harness-docker/actions/runs/46268921749)). The [capture record](capture-provenance.json) identifies the images, capture times and runtime checks.

To refresh these assets, dispatch the [README screenshot workflow](../.github/workflows/capture-readme.yml) and the [Super Agent screenshot workflow](../.github/workflows/capture-superagent.yml) for the same published version and revision. Review the PNGs and combine both capture records before updating the README captions.
