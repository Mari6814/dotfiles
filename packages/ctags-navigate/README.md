# ctags-navigate

A Git-aware ctags index plus a terminal symbol picker.

`ctags-navigate` builds a master tags file under
`/tmp/ctags-navigate-$UID/<workspace-hash>/` from one cached ctags part per
directory. Unchanged directory parts are reused, so ctags only scans files in
directories whose contents changed. The master file is the concatenation of the
current parts, sorted for Vim-compatible tag lookup.

Only Git work trees are indexed. Git's ignore rules decide which files belong
to the project; the tool refuses to run outside Git or at the filesystem root.

## Requirements

- Bash
- Git
- Universal Ctags (`ctags`)
- fzf for the interactive picker and `--non-interactive` matching
- `sha256sum` or `shasum`
- `sort`, `awk`, `find`, `stat`, and standard POSIX utilities

## Installation

Put `dot-local/bin/ctags-navigate` somewhere on `PATH`.

The optional shell integration in `dot-bashrc.d/ctags-navigate.sh` binds
`C-x C-t` to insert a symbol location at the prompt and defines
`_ctags_navigate_complete`. That completion helper still has to be registered
per command, for example
`complete -F _ctags_navigate_complete mycommand`. The tmux fragment in
`dot-tmux.d/ctags-navigate.conf` forwards `prefix + C-t` to the binding.
Neither is needed for direct CLI use.

## Usage

```sh
ctags-navigate                  # fzf picker, open in $EDITOR
ctags-navigate --format path    # fzf picker, print the selected path
ctags-navigate --non-interactive add
ctags-navigate --rebuild        # force ctags to run again
```

Machine-readable modes for editor integrations:

```sh
ctags-navigate --ensure-index          # build/update, print master tags path
ctags-navigate --tags-path             # print path without building
ctags-navigate --declarations SYMBOL    # TYPE<US>PATH<US>LINE<US>COL<US>TEXT<US>ROOT
ctags-navigate --references SYMBOL
ctags-navigate --navigate [SYMBOL]
ctags-navigate --complete PREFIX
ctags-navigate --root                  # print the Git root
```

The bundled Bash integration uses `--raw` to insert the selected location.
`--raw` is picker-only and prints
`ACTION<US>PATH<US>LINE<US>SYMBOL<US>ROOT`.

Machine record fields:

```text
TYPE<US>PATH<US>LINE<US>COL<US>TEXT<US>ROOT
```

- **`TYPE`** `D` for declarations, `R` for references
- **`PATH`** absolute file path
- **`LINE`** 1-based line number
- **`COL`** 1 for declarations; match column for references
- **`TEXT`** tag name for declarations; matched word for references
- **`ROOT`** absolute Git root

`--navigate` emits all declaration records first, then all reference records.
An empty query means all symbols. Query modes exit 0 even when nothing matches.
Kind and scope are not included in machine records.

Matching is not semantic: `--declarations` matches exact tag names,
`--references` matches whole words with `git grep -w -F`, `--complete` matches
name prefixes, and the picker/`--non-interactive` use fzf's fuzzy matching
against `FILE/SYMBOL`. Comments and strings can match reference queries. Reference results suppress
one match per declaration location, so a line that both declares and uses a
symbol still reports the additional use.

`--format` and `--absolute` only affect the interactive picker and
`--non-interactive`; machine modes always emit absolute paths.

Universal Ctags controls which kinds are emitted. Shell here-document kinds are
disabled explicitly, and kinds disabled by your ctags configuration (for
example C prototypes) will not appear. Changing ctags configuration requires
`--rebuild`.

File names containing control characters (tab, newline, unit separator, ESC,
and so on) are skipped with a warning because the tags and manifest formats
cannot represent them safely. Symlinks are skipped so the same source is not
indexed twice. ctags escape sequences in tag names and file paths are decoded.
Git roots and state directories containing control characters are refused.

## Cache and configuration

The cache key is the Git root path plus the cache format version. A relative
`CTAGS_NAVIGATE_STATE_DIR` is resolved against the invocation directory. Old
directory parts are pruned whenever the index is updated. The cache is
disposable: delete the directory or use `--rebuild` to start over.

The ctags identity in the cache includes the executable path and its stat
information. If you change ctags configuration files, run `--rebuild`.

Environment variables:

- **`CTAGS_NAVIGATE_STATE_DIR`** cache directory (default `/tmp/ctags-navigate-$UID`)
- **`CTAGS_NAVIGATE_CTAGS`** ctags executable (default `ctags`)
- **`CTAGS_NAVIGATE_GIT`** git executable (default `git`)
- **`CTAGS_NAVIGATE_LOCK_TIMEOUT`** seconds to wait for the index lock (default `60`)
- **`CTAGS_NAVIGATE_MAX_ALL_SYMBOLS`** cap for an all-symbol reference search (default `5000`)

Exit status is `0` for success including no matches and picker cancel, `1` for
runtime or configuration errors, and `2` for invalid usage.

## Tests

```sh
bash tests/ctags-navigate.sh
```
