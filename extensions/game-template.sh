# Steam Workshop Downloader Script Extension template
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
                return 404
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
                return 404
            else
                printf '%s' "$html"
                printf '%s' "$html" > "$SWDS_CACHEDIR/wsitemname/$wsid"
            fi
        fi
        return 0
    }
fi

# Code to execute each loop when iterating through workshop items
function EXTENSION_WSITEM_LOOP() {
    local DEBUG="$1"
    local WORKSHOPID="$2"
    local SUSER="$3"
    local WSITEMS="$4"
    shift $#
    # Put code here
}

# Code to execute before running SteamCMD
function EXTENSION_BEFORE() {
    local DEBUG="$1"
    local SUSER="$2"
    local WSITEMS="$3"
    shift $#
    # Put code here
}

# Code to execute after running SteamCMD (only runs when SteamCMD succeeds)
function EXTENSION_AFTER() {
    local DEBUG="$1"
    local SUSER="$2"
    local WSITEMS="$3"
    shift $#
    # Put code here
}
