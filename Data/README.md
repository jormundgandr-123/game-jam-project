# Game data

Everything the game plays with lives in `game_data.json`. No problem, action,
score or tax rate is hardcoded in the scripts, so new content is just new JSON.

Edit the file, save it, and start a run with **Start**. If the game is already
playing, the next round reloads the file automatically. Anything that looks
wrong (a missing title, a culprit index that points nowhere, an approach that
is not listed) is printed as a warning in Summer's Output panel and the game
keeps running with a safe fallback.

## Blocks

| Block | What it holds |
| --- | --- |
| `settings` | Starting mood and funds, days per round, evidence slots, tax base, mood range |
| `approaches` | The speech approaches you can pick, e.g. `Blame`, `Point out`, `Defend` |
| `actions` | War room actions: `title`, `funds`, `days`, `reliability` (text shown), `reliable` (true = intel shows the clue) |
| `speech` | Points for right culprit / approach / mistake / true evidence, the approval threshold, and the mood change per score band |
| `taxes.tiers` | Mood band → willingness label and tax rate |
| `intel` | The filler lines around gathered intel. `{country}` and `{day}` are replaced |
| `problems` | One entry per round; rounds cycle through them in order |

## A problem

```json
{
  "id": "unique_name",
  "title": "Shown on the briefing",
  "memo": "The situation, in the minister's voice.",
  "culprit": 1,
  "approach": "Point out",
  "mistake": 0,
  "mistakes": ["First mistake option", "Second mistake option"],
  "intel_clue": "The sentence good intel reveals.",
  "countries": [
    {"name": "Country A", "dossier": "What the war room knows.", "facts": [
      {"text": "A claim the player can file as evidence.", "is_true": false}
    ]}
  ]
}
```

`culprit` is the index of the country that did it. `mistake` is the index of the
honest admission that fits the speech. Two or more countries are required; add a
fourth or fifth and the war room map grows with it. Facts marked `"is_true": true`
are the ones that score as decisive evidence.
