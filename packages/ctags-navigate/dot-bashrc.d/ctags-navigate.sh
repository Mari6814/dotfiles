# shellcheck shell=bash
SOURCED="${BASH_SOURCE[0]}@$(date +%H%m%S):${SOURCED:-}"
export SOURCED

# Older versions defined a ctags-navigate shell function; drop it so direct
# CLI use reaches the executable.
unset -f ctags-navigate 2>/dev/null || true

if [[ $- == *i* ]]; then
    # Resolve single-command aliases (e.g. e='vim'), but not aliases that
    # expand to a command plus arguments (e.g. evim='e ~/.vimrc').
    _ctags_navigate_resolve_alias() {
        local cmd=$1 value i

        [[ -n $cmd ]] || return

        for ((i = 0; i < 10; i++)); do
            cmd=${cmd##*/}
            value=$(alias -- "$cmd" 2>/dev/null) || break
            value=${value#*=}

            case $value in
            \'*\') value=${value:1:${#value}-2} ;;
            \"*\") value=${value:1:${#value}-2} ;;
            esac

            [[ $value != *[[:space:]]* ]] || break
            [[ -n $value && $value != "$cmd" ]] || break
            cmd=$value
        done

        printf '%s\n' "$cmd"
    }

    # Extract the command being typed before the cursor. This tokenizes the
    # prefix just enough to respect quotes and command separators.
    _ctags_navigate_command() {
        local line=$1 i c cmd
        local quote='' word=''
        local -a words=()

        for ((i = 0; i < ${#line}; i++)); do
            c=${line:i:1}
            if [[ -n $quote ]]; then
                if [[ $c == "$quote" ]]; then
                    quote=
                else
                    word+=$c
                fi
                continue
            fi

            case $c in
            \' | \") quote=$c ;;
            \\)
                i=$((i + 1))
                word+=${line:i:1}
                ;;
            ';' | '|' | '&')
                words=()
                word=
                ;;
            [[:space:]])
                if [[ -n $word ]]; then
                    words+=("$word")
                    word=
                fi
                ;;
            *) word+=$c ;;
            esac
        done
        [[ -z $word ]] || words+=("$word")

        i=0
        while ((i < ${#words[@]})); do
            if [[ ${words[i]} =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then
                i=$((i + 1))
                continue
            fi

            case ${words[i]} in
            sudo | doas | env | command | exec | nohup | time | builtin)
                i=$((i + 1))
                while ((i < ${#words[@]})) && [[ ${words[i]} == -* ]]; do
                    [[ ${words[i]} == -[ug] ]] && i=$((i + 1))
                    i=$((i + 1))
                done
                ;;
            *) break ;;
            esac
        done

        cmd=${words[i]:-}
        _ctags_navigate_resolve_alias "$cmd"
    }

    # Actions offered for the command currently being edited.
    _ctags_navigate_actions() {
        local cmd=$1

        case $cmd in
        cd)
            printf '%s' 'enter=dirname'
            ;;
        vim | nvim | vi)
            printf '%s' 'enter=location-vim,alt-p=path,alt-d=dirname'
            ;;
        code | codium)
            printf '%s' 'enter=location-code,alt-p=path,alt-d=dirname'
            ;;
        *)
            printf '%s' 'enter=location-generic,alt-p=path,alt-f=filename,alt-d=dirname,alt-s=symbol'
            ;;
        esac
    }

    # Build the text to insert at the prompt.
    _ctags_navigate_text() {
        local action=$1 file=$2 line=$3 name=$4 dir

        case $action in
        location-vim)
            printf '+%s %q' "$line" "$file"
            ;;
        location-code)
            printf -- '-g %q:%s' "$file" "$line"
            ;;
        location-generic | open-editor)
            printf '%q:%s' "$file" "$line"
            ;;
        path)
            printf '%q' "$file"
            ;;
        filename)
            printf '%q' "${file##*/}"
            ;;
        dirname)
            dir=${file%/*}
            [[ $dir == "$file" ]] && dir=.
            printf '%q' "$dir"
            ;;
        symbol)
            printf '%q' "$name"
            ;;
        *)
            return 1
            ;;
        esac
    }

    # Direct CLI use is handled by the ctags-navigate executable, which opens
    # the selection in $EDITOR by default. The helpers below only insert and
    # complete symbol locations on the command line.

    # Run the picker and print one raw record. The query seeds fzf's search.
    _ctags_navigate_pick() {
        local actions=$1 query=$2

        if [[ -n $query ]]; then
            command ctags-navigate --raw --actions "$actions" -- "$query" || return
        else
            command ctags-navigate --raw --actions "$actions" || return
        fi
    }

    _ctags_navigate_insert() {
        local line cmd raw action file line_no name text
        local query start actions

        line=${READLINE_LINE:0:READLINE_POINT}
        cmd=$(_ctags_navigate_command "$line")
        actions=$(_ctags_navigate_actions "$cmd")

        # The token immediately before the cursor is the symbol being typed:
        # use it as the initial fzf query and replace it with the selection.
        if [[ $line =~ (^|[[:space:]])([^[:space:]]*)$ ]]; then
            query=${BASH_REMATCH[2]}
            start=$((${#line} - ${#query}))
        else
            query=
            start=${#line}
        fi

        # Do not treat the command itself as the symbol to replace.
        if ((start == 0)); then
            query=
            start=${#line}
        fi

        raw=$(_ctags_navigate_pick "$actions" "$query") || return
        [[ -n $raw ]] || return

        IFS=$'\x1f' read -r action file line_no name _ <<<"$raw"
        text=$(_ctags_navigate_text "$action" "$file" "$line_no" "$name") || return
        [[ -n $text ]] || return

        local after=${READLINE_LINE:READLINE_POINT} suffix=
        if [[ $after =~ ^([^[:space:]]*)(.*)$ ]]; then
            suffix=${BASH_REMATCH[2]}
        fi

        READLINE_LINE="${READLINE_LINE:0:start}${text}${suffix}"
        READLINE_POINT=$((start + ${#text}))
    }

    # Tab completion: fzf picks a symbol with the word being completed as its
    # initial query, and readline replaces that word with the selected text
    # (the action's text, e.g. FILE:LINE). Register it per command, e.g.:
    #     complete -F _ctags_navigate_complete mycommand
    _ctags_navigate_complete() {
        local cmd=$1 query=$2 raw action file line_no name text actions

        COMPREPLY=()
        actions=$(_ctags_navigate_actions "$cmd")

        raw=$(_ctags_navigate_pick "$actions" "$query") || return
        [[ -n $raw ]] || return

        IFS=$'\x1f' read -r action file line_no name _ <<<"$raw"
        text=$(_ctags_navigate_text "$action" "$file" "$line_no" "$name") || return
        [[ -n $text ]] || return

        COMPREPLY=("$text")
    }

    bind -x '"\C-x\C-t": _ctags_navigate_insert'
fi
