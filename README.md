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
