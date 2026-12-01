#!/usr/bin/env bash
#  vim:ts=4:sts=4:sw=4:et
#
#  Author: Hari Sekhon
#  Date: 2020-09-25 23:37:23 +0100 (Fri, 25 Sep 2020)
#
#  https://github.com/HariSekhon/Spotify-Playlists
#
#  License: see accompanying Hari Sekhon LICENSE file
#
#  If you're using my code you're welcome to connect with me on LinkedIn
#  and optionally send me feedback to help steer this or other code I publish
#
#  https://www.linkedin.com/in/HariSekhon
#

set -euo pipefail
[ -n "${DEBUG:-}" ] && set -x
srcdir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash_tools="$srcdir/../bash-tools"

if [ -d "$srcdir/../../bash-tools" ]; then
    bash_tools="$srcdir/../../bash-tools"
fi

# shellcheck disable=SC1090,SC1091
. "$bash_tools/lib/spotify.sh"

# shellcheck disable=SC2034,SC2154
usage_description="
Duduplicates Discover Backlog tracks against itself and then removes tracks already in main playlists
"

# used by usage() in lib/utils.sh
# shellcheck disable=SC2034
usage_args=""

help_usage "$@"

export SPOTIFY_PRIVATE=1

spotify_token

export SPOTIFY_DELETE_IGNORE_IRREGULAR_IDS=1

cd "$srcdir/.."

# run after updates in ../Makefile so skip this for speed
#make pullstash

process_playlist(){
    local playlist="$1"
    local playlist_id
    playlist_id="$("$bash_tools/spotify/spotify_playlist_name_to_id.sh" "$playlist")"
    timestamp "Discover Backlog Dedupe on playlist '$playlist' id '$playlist_id'"

    # massively improved these speeds by replacing with offline comparisons to bypass API lookups
    #time {

        # using local offline URI + track name comparisons to avoid API calls
        # the trade off of this is that re-running this without running an intervening download will try to
        # re-delete the same tracks but that is done by URI so it's a noop and idempotently safe
        # in normal operation this is called in ../Makefile after updates anyway
        #time {
            # Spotify's API gets random errors, so need to retry a couple times,
            # more for huge discover backlog loaded (now 100+ playlists loaded > 10,000 tracks)
            #for _ in {1..6}; do
                # retries are now done in spotify_api.sh
                "$srcdir/../delete_tracks_already_in_playlists.sh" "$playlist_id"  # || continue
            #    break
            #done
        #}

        # do dedupe after as it's likely that many tracks will already be removed and doesn't have to deduped
        # this will reduce the possible list of tracks to check later for dedupes

        # this will use live API and try to remove the same tracks found above or any others, but it's not worth
        # redownloading the playlist before re-running this

        # due to improvements in the above local code, we don't need this API call version any more
        #return

        #echo
        #time {
        #    # this often gets a "500 Internal Server Error" after 1100 track deletions (11 batched calls),
        #    # seems like a bug in Spotify's API,
        #    # so run more than once to work around the problem
        #    # also, will hit "400 Could not remove tracks, please check parameters."
        #    # if you delete any tracks from Discover Backlog while this is running it'll throw the track positions off
        #    #for _ in {1..6}; do
        #        # retries are now done in spotify_api.sh
        #        "$bash_tools/spotify/spotify_delete_any_duplicates_in_playlist.sh" "$playlist_id"  # || continue
        #    #    break
        #    #done
        #}
    #}

    echo
    echo
}

while read -r playlist; do
    process_playlist "$playlist"
done < <(sed 's/#.*//; /^[[:space:]]*$/d' "$srcdir/../private/todo_playlists.txt")
