# Steam Workshop Downloader Script Extension for Rimworld
# Environment provided by SWDS: SWDS_GAME, SWDS_OUTPUT_ROOT, SWDS_DL_RT, SWDS_CACHEDIR
# Callback signatures:
#   EXTENSION_WSITEM_LOOP <Debug - 0|1> <WorkshopID> <SteamUser> <WorkshopItemList>
#   EXTENSION_BEFORE      <Debug - 0|1> <SteamUser> <WorkshopItemList>
#   EXTENSION_AFTER       <Debug - 0|1> <SteamUser> <WorkshopItemList>

# Fallback helpers only used when sourced by older versions of SWDS
if ! declare -F debug >/dev/null; then
    function debug() {
        if [[ $DEBUG == "1" ]]; then
            echo >&2 "DEBUG: $*"
        fi
    }
fi

if ! declare -F getgamename >/dev/null; then
    function getgamename() {
        local appid="$1"
        if [[ ! "$appid" =~ ^[0-9]+$ ]]; then
            debug "getgamename: Invalid AppID '$appid'"
            return 2
        fi
        if [[ -e "$SWDS_CACHEDIR/gamename/$appid" ]]; then
            printf '%s' "$(< "$SWDS_CACHEDIR/gamename/$appid")"
            debug "Found cache file: $SWDS_CACHEDIR/gamename/$appid"
        else
            debug "Fetching store page"
            local pattern='(?<=data-appname="&quot;).*(?=&quot;")'
            local html EC
            html=$(curl 2>/dev/null -f "https://store.steampowered.com/app/$appid" | grep -oP "$pattern")
            EC=$?
            if [[ $EC -ne 0 || -z "$html" ]]; then
                debug "getgamename: AppID input was $appid, and grep exited with code $EC"
                return 1
            else
                printf '%s' "$html"
                printf '%s' "$html" > "$SWDS_CACHEDIR/gamename/$appid"
            fi
        fi
        return 0
    }
fi

if ! declare -F getworkshopname >/dev/null; then
    function getworkshopname() {
        local wsid="$1"
        if [[ ! "$wsid" =~ ^[0-9]+$ ]]; then
            debug "getworkshopname: Invalid Workshop ID '$wsid'"
            return 2
        fi
        if [[ -e "$SWDS_CACHEDIR/wsitemname/$wsid" ]]; then
            printf '%s' "$(< "$SWDS_CACHEDIR/wsitemname/$wsid")"
        else
            local pattern='(?<=\<div class="workshopItemTitle"\>).*(?=\<\/div\>)'
            local html EC
            html=$(curl 2>/dev/null -f "https://steamcommunity.com/sharedfiles/filedetails/?id=$wsid" | grep -oP "$pattern")
            EC=$?
            if [[ $EC -ne 0 || -z "$html" ]]; then
                debug "getworkshopname: Workshop ID input was $wsid, and grep exited with code $EC"
                return 1
            else
                printf '%s' "$html"
                printf '%s' "$html" > "$SWDS_CACHEDIR/wsitemname/$wsid"
            fi
        fi
        return 0
    }
fi

echo "Rimworld extension is active"

# filename_convert - Converts the input string to a format that is safe for filenames.
function filename_convert() {
    local input="$*"
    debug "Converting filename: $input"
    local output=""
    local counter char
    for (( counter=0 ; counter < ${#input} ; counter++ )); do
        char="${input:$counter:1}"
        if [[ $char =~ [a-zA-Z0-9._] ]]; then
            output="$output$char"
        elif [[ $char =~ [-] ]]; then
            output="$output$char"
        elif [[ $char =~ [()] ]]; then
            output="$output$char"
        elif [[ $char =~ []] ]]; then
            output="$output$char"
        elif [[ $char =~ [[] ]]; then
            output="$output$char"
        elif [[ $char =~ [+] ]]; then
            output="${output}plus"
        elif [[ $char =~ [=] ]]; then
            output="${output}equals"
        elif [[ $char =~ [\&] ]]; then
            output="${output}and"
        elif [[ $char =~ [,?\!] ]]; then
            output="$output"
        else
            output="${output}_"
        fi
    done
    printf '%s' "$output"
}

# Code to execute each loop when iterating through workshop items
function EXTENSION_WSITEM_LOOP() {
    local DEBUG="$1"
    local WORKSHOPID="$2"
    local SUSER="$3"
    local WSITEMS="$4"
    shift $#
    debug "Ran EXTENSION_LOOP $DEBUG $WORKSHOPID '$SUSER' '$WSITEMS'"
}

# Code to execute before running SteamCMD
function EXTENSION_BEFORE() {
    local DEBUG="$1"
    local SUSER="$2"
    local WSITEMS="$3"
    shift $#
    debug "Ran EXTENSION_BEFORE $DEBUG '$SUSER' '$WSITEMS'"
    # There's nothing to see here
}

# Code to execute after running SteamCMD
function EXTENSION_AFTER() {
    local DEBUG="$1"
    local SUSER="$2"
    local WSITEMS="$3"
    shift $#
    debug "Ran EXTENSION_AFTER $DEBUG '$SUSER' '$WSITEMS'"
    local DL_RT="${SWDS_DL_RT:-$HOME/Downloads/SteamWorkshop/Appid-294100}"
    local DL_DIR="$DL_RT/steamapps/workshop/content/294100"
    local DEST_DIR="${SWDS_OUTPUT_ROOT:-$HOME/Downloads/SteamWorkshop}/Rimworld/Mods"
    local EC had_error=0
    local -a mv_args=()
    mkdir -p "$DEST_DIR"
    EC=$?
    if [[ $EC -gt 0 ]]; then
        echo >&2 "Could not create directory: $DEST_DIR"
        return 1
    fi
    if [[ "$DEBUG" == "1" ]]; then
        mv_args+=("-v")
    fi
    for i in $WSITEMS; do
        if [[ ! "$i" =~ ^[0-9]+$ ]]; then
            echo >&2 "Skipping invalid Workshop ID: $i"
            had_error=1
            continue
        fi
        debug "Processing $i"
        local cf="$DL_DIR/$i"
        #if [[ ! -d "$cf" ]]; then
        #    echo >&2 "Missing expected directory for Workshop ID $i: $cf"
        #    had_error=1
        #    continue
        #fi
        local abf="$DL_DIR/$i/About/About.xml" # TODO: Check if case sensitivity is an issue. I'm expecting that since most modders presumably use Windows when making their mods, that they might not care about the case of file/directory names.
        if [[ ! -f "$abf" ]]; then
            echo >&2 "Missing mod manifest file for Workshop ID $i: $abf"
            echo >&2 "Rimworld directory structures expect this file, indicating that this mod may be broken or truncated"
            had_error=1
            continue
        fi
        local n nn dest_file
        n=$(getworkshopname "$i")
        if [[ $? -ne 0 || -z "$n" ]]; then
            echo >&2 "Could not determine Workshop title for $i; leaving directory named $DL_DIR/$i and not moving it"
            had_error=1
            continue
        fi
        nn=$(filename_convert "$n")
        if [[ -z "$nn" ]]; then
            echo >&2 "Sanitized filename for $i was empty; leaving files in $DL_DIR/$i"
            had_error=1
            continue
        fi
        dest_file="$DEST_DIR/$nn"
        if [[ -e "$dest_file" ]]; then
            dest_file="$DEST_DIR/${nn}_${i}"
            debug "Filename collision detected; using ${nn}_${i}"
        fi
        debug "New path: $dest_file"
        mv "${mv_args[@]}" -- "$cf" "$dest_file"
        EC=$?
        if [[ $EC -gt 0 ]]; then
            echo >&2 "Failed to move mod to $dest_file: exit code of mv was $EC"
            had_error=1
            continue
        fi
        rmdir "$DL_DIR/$i" 2>/dev/null || true
    done

    # Clean up SteamCMD runtime metadata only when opted out of keeping cache
    if [[ "${KEEP_STEAM_CACHE:-false}" != "true" && $had_error -eq 0 ]]; then
        rm -f "$DL_RT/steamapps/workshop/appworkshop_294100.acf"
    fi
    # Remove parent directories only if empty so unexpected or failed files are preserved
    rmdir "$DL_DIR" \
        "$DL_RT/steamapps/workshop/content" \
        "$DL_RT/steamapps/workshop" \
        "$DL_RT/steamapps" \
        "$DL_RT" 2>/dev/null || true

    return "$had_error"
}
