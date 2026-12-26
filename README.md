# Omarchy's command list in Blood

How much time does it take to list every visible Omarchy command? On my Framework laptop, `omarchy commands --json` took 98 ms. A standalone [Blood](https://github.com/anomalyco/blood) program wrote the same 266,301 bytes in 6.3 ms.

| Command | Mean | Sample SD | Median | Min–max |
|---|---:|---:|---:|---:|
| `omarchy commands --json` | 98.036 ms | 1.729 ms | 97.646 ms | 95.746–102.549 ms |
| `./omarchy-commands-blood` | 6.345 ms | 0.202 ms | 6.280 ms | 6.111–6.912 ms |

That's **15.45× faster** using the unrounded means. The comparison covers one command on one machine. The Blood program only prints the catalogue. It can't dispatch commands or replace the Omarchy CLI.

[Raw hyperfine results](results/timings.json) · [Blood source](main.blood) · [Reference output](results/reference.json)

## Getting the same answer

The first thing to get right was the directory. Scanning `/usr/share/omarchy/bin` missed nine visible commands. The [router](https://github.com/omacom/omarchy/blob/589af3386cb484a0851bca6489bbee01324c13b5/bin/omarchy) looks beside the path you invoke it through. On this machine that's `/usr/sbin`, a symlink to `/usr/bin`.

Both programs scanned 758 executable files and listed 510 commands. Blood reads the headers again on every run. It never runs those files, starts a subprocess or caches the output. It expects readable files with UTF-8 metadata in one directory and uses C sort order.

[compare.sh](compare.sh) points Blood at the router's directory with `CATALOGUE_BIN` and disables the router's fallback with `OMARCHY_SYSTEM_BIN_DIR=''`. It checks that each listed executable exists there, then runs `cmp` before timing. The default Omarchy invocation also matched, down to the final newline.

The [fixtures](fixtures.py) cover aliases, hidden commands, fallback summaries, malformed metadata, the 80-line cutoff, escaping, sort ties, non-executables, links and binary headers. One test edits a header between runs. The synthetic commands leave a marker and exit 97 if anything runs them. All tests passed.

## Run it on your machine

On Linux x86-64, put `omarchy` on your PATH. You'll need Bash, GNU awk, coreutils, jq, cmp, Python 3 and Clang 16+. Blood 0.0.23 requires glibc 2.27+ and a Haswell or Zen CPU or newer.

If you already have Blood 0.0.23 and hyperfine 2.0.0, skip the download. Otherwise run this in the repository root to keep both tools in `.tools`.

```sh
(
  set -eu
  mkdir -p .tools
  cd .tools
  curl -fLsS https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-linux-x86_64.tar.gz -o blood.tar.gz
  curl -fLsS https://github.com/sharkdp/hyperfine/releases/download/v2.0.0/hyperfine-v2.0.0-x86_64-unknown-linux-gnu.tar.gz -o hyperfine.tar.gz
  echo '22bc7b4896607dfc0d69dab91db54416b94367b81646e77d12054f682866ec9a  blood.tar.gz' | sha256sum -c -
  echo 'ae2beda2ac99c098427e4f755244552daf20e514422889cca6d44421e2d93c87  hyperfine.tar.gz' | sha256sum -c -
  tar xzf blood.tar.gz
  tar xzf hyperfine.tar.gz
  ln -sfn hyperfine-v2.0.0-x86_64-unknown-linux-gnu/hyperfine hyperfine
)
```

```sh
./experiment.sh
```

The script runs `blood check` and builds with `blood build catalogue.main --release --opt 3 -o ./omarchy-commands-blood`. Blood needs a compiler cache outside the checkout, so the script creates a temporary one unless you've set `BLOOD_CACHE_DIR`. The executable itself only needs libc and the Linux loader.

After the fixtures and byte comparison pass, hyperfine writes a new `results.XXXXXX/timings.json`. Run `CHECK_ONLY=1 ./experiment.sh` to skip timing. To test an Omarchy checkout, set `OMARCHY_PATH` to its root and put its `bin` first on PATH. Your command count may differ.

## What I measured

On 26 December 2026, hyperfine 2.0.0 ran Omarchy first, then Blood. Each got five warmups and 30 measured runs with `--shell=none` and `LC_ALL=C`. Wall time includes startup and writing JSON to `/dev/null`. The filesystem cache was warm. The table shows sample standard deviations. The [earlier Python measurements](results/baseline.json) don't enter the ratio.

- Framework Laptop 13 Pro, Intel Core Ultra X9 388H, 16 logical CPUs, 62 GiB usable RAM
- Omarchy 4.6.0.r9776.g589af33, x86-64 Linux 7.3.10-7-omarchy, glibc 2.44
- Blood 0.0.23 (`#304e45c1`, standard library store `#ce5d0f30`), Clang 23.1.7
- Bash 5.3.20, GNU awk 5.4.2, coreutils 9.12, jq 1.8.2, Python 3.14.10

The installed router matched Omarchy commit [589af338](https://github.com/omacom/omarchy/commit/589af3386cb484a0851bca6489bbee01324c13b5) byte for byte. The [router docs](https://github.com/omacom/omarchy/blob/589af3386cb484a0851bca6489bbee01324c13b5/docs/cli-router.md) and [CLI tests](https://github.com/omacom/omarchy/blob/589af3386cb484a0851bca6489bbee01324c13b5/test/cli) describe the upstream behaviour. The [Omarchy license](results/OMARCHY-LICENSE) accompanies the saved catalogue.

To check against that exact router and catalogue, run these commands in Bash after building.

```bash
set -eo pipefail
rev=589af3386cb484a0851bca6489bbee01324c13b5
curl -fsSL "https://raw.githubusercontent.com/omacom/omarchy/$rev/bin/omarchy" | cmp "$(type -P omarchy)" -
LC_ALL=C omarchy commands --json | cmp results/reference.json -
./omarchy-commands-blood | cmp results/reference.json -
```

## What happens when you press Tab?

Bash has its own [Omarchy completion function](https://github.com/omacom/omarchy/blob/589af3386cb484a0851bca6489bbee01324c13b5/default/bash/completions). Speeding up the JSON listing leaves that function untouched. It runs grep across the command files and loops over filenames in Bash to find suggestions.

In a second experiment I replaced those two loops with a [Blood scanner](completion/main.blood) and a [small Bash adapter](completion/scan.bash). The rest of the completion function still runs, including its argument parser. Each request starts the scanner and reads the files again.

| Input before Tab | Suggestions | Original mean ± SD | With Blood mean ± SD | Speedup |
|---|---:|---:|---:|---:|
| `omarchy ` | 95 | 33.034 ± 0.293 ms | 13.477 ± 0.227 ms | 2.45× |
| `omarchy snapshot ` | 4 | 29.288 ± 0.430 ms | 12.952 ± 0.228 ms | 2.26× |
| `omarchy models ` | 14 | 29.715 ± 0.341 ms | 13.576 ± 0.354 ms | 2.19× |

That saves 16 to 20 ms per completion on this laptop. Peak resident memory rose from 4.6–4.8 MiB to about 6.5 MiB. The benchmark measures the time to produce suggestions. It excludes drawing them in the terminal and running the selected command.

Run `./completion/experiment.sh` with the tools and machine setup above. It checks the installed Bash file against the SHA-256 of the pinned revision and builds with `blood build tabscan.main --release --opt 3 -o scan`. The script makes a temporary copy of the completion function. It leaves shell configuration alone.

The [tests](completion/verify.py) compare Bash return codes and ordered suggestions for 15 installed cases, plus synthetic files covering aliases, hidden entries, links and edits. The scanner assumes ordinary Omarchy filenames and routes without tabs or newlines. It scans whole files because completion accepts metadata below the header. Dynamic value providers such as the theme list bypass this scan and weren't timed.

[Raw hyperfine results](results/completion.json) contain 30 batches after five warmups per case with `LC_ALL=C.UTF-8` and `--shell=none`. Each batch starts Bash once, sources the completion script and calls the function five times. The table reports the mean and sample SD of batch times divided by five. To recalculate the pairwise ratios, run `python3 completion/report.py results/completion.json`.

### Moving the rest of these three completions into Blood

The [standalone path](completion/main.blood) reads the metadata, resolves aliases, parses literal leading argument choices and filters by the current word. Bash only passes the words and reads the answers into COMPREPLY. This rerun measures all three paths with the same five-call batches as above.

| Input | Original ms ± SD | Assisted ms ± SD | Standalone ms ± SD | Original / standalone |
|---|---:|---:|---:|---:|
| `omarchy ` | 32.914 ± 0.658 | 13.617 ± 0.174 | 8.451 ± 0.167 | 3.89× |
| `omarchy snapshot ` | 29.196 ± 0.378 | 12.884 ± 0.260 | 5.336 ± 0.157 | 5.47× |
| `omarchy models ` | 29.610 ± 0.362 | 13.431 ± 0.252 | 5.403 ± 0.436 | 5.48× |

Seven ordered comparisons passed, including partial words. The standalone version targets the root and a single group with literal choices. It assumes the selected bin directory (default `/usr/bin`) and Bash 5.3's small associative array ordering. It doesn't handle dynamic providers, general flag parsing or arbitrary nested arguments. Keep the existing completion function for those.

The [three-way samples](results/completion-three-way.json) include the slower first standalone models batch flagged by hyperfine. Run `./completion/experiment.sh` for all three variants or `./completion/scan models ''` after building to see the standalone results.

## Searching the Apps grid

Super+Alt+Space opens the Apps grid on this setup. Super+Space opens the root menu, which has a different search path. The grid calls [AppSearch.js](https://github.com/omacom/omarchy/blob/589af3386cb484a0851bca6489bbee01324c13b5/shell/services/AppSearch.js) on each edit. I ran that exact file in Quickshell 0.3.2 (Qt 6.12.1) offscreen and compared it with a [resident Blood process](launcher/main.blood).

| Query | Original mean ± SD | Blood round trip mean ± SD | Speedup |
|---|---:|---:|---:|
| Empty filter | 0.0827 ± 0.0146 ms | 0.0500 ± 0.0102 ms | 1.65× |
| Typing `codex` one character at a time | 0.4980 ± 0.0096 ms | 0.0607 ± 0.0098 ms | 8.21× |
| `web browser` | 0.4973 ± 0.0155 ms | 0.0600 ± 0.0149 ms | 8.29× |

Typing all five letters saved about 2.2 ms in total. I wouldn't add a background process to my desktop for that alone.

Quickshell supplied 75 desktop entries, 60 visible after filtering. The [probe](launcher/Probe.qml) sends the fields and visibility flags once. Blood keeps them in memory and computes the scores and order afresh for each request. The original reads Quickshell objects directly. That difference in data access matters. Both paths return app objects to QML, and the Blood time includes JSON and pipe traffic. Neither time includes initial loading, starting the worker, rendering, icon or version lookups, or launching an app.

The probe checked ordered entry indices and scores for 17 queries on both the live list and six synthetic entries. It covers ties, acronyms, hidden entries, empty names, multiple terms and Unicode examples. It doesn't establish identical Unicode behaviour for every locale. The worker expects one JSON line per request and a client that waits for the response. A desktop integration would also need to refresh entries when apps change.

Run `./launcher/experiment.sh` with Quickshell and the pinned Omarchy installation. It verifies the upstream script and builds with `blood build launcher.main --release --opt 3 -o search`. The probe uses a temporary runtime directory and opens no windows. Set `CHECK_ONLY=1` to skip timing.

The [raw samples](results/launcher.json) contain pairs of elapsed milliseconds in original, Blood order. After five warmups, each of 30 batches measures 50 searches per implementation with QML's millisecond clock. The SD describes batch averages. An in-process timer keeps shell startup out of the results. Recalculate with `python3 launcher/report.py results/launcher.json`.
