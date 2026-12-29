# Lists the places of private data in the history of the repository, as git prints it:
#
#   git log --format=fuller --raw --patch --text --unified=0
#
# With plain=1, it reads any other text instead.
#
# It never prints what it found, because the log of a check is public and outlives the
# commit. Exits with 1 if it lists anything.

function report(place, kind) {
    if (!((place, kind) in is_reported)) {
        print place ": " kind
        is_reported[place, kind] = 1
        is_private = 1
    }
}

BEGIN {
    letter = "[a-z0-9._%+-]"
    LONG_ADDRESS = "^" letter letter letter "+@" letter letter letter "+[.][a-z][a-z]+$"
}

# Reports each private detail in a line of text.
function examine(place, text,    rest, found, is_binary) {
    is_binary = text ~ /[\001-\010\016-\037]/
    rest = text
    while (match(rest, /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z][A-Za-z]+/)) {
        found = tolower(substr(rest, RSTART, RLENGTH))
        rest = substr(rest, RSTART + RLENGTH)
        # These stand for no person:
        # - the authors of commits, and GitHub, whose Dependabot signs with its address
        # - examples
        # - the user in the address of a repository, and the name of a picture for a finer
        #   screen, which only look like an address
        # - whatever a library names in its files: their copies stay unchanged, and the
        #   library published it itself
        # - a few letters around a sign in a line that is no text, such as that of a picture
        if (found !~ /^(noreply@(anthropic|github)|support@github)\.com$/ &&
            found !~ /@users\.noreply\.github\.com$/ &&
            found !~ /@example\.(com|net|org)$/ &&
            found !~ /^git@/ &&
            found !~ /@[23]x\.(png|jpg|jpeg|pdf|heic|webp)$/ &&
            place !~ /\/third_party\// &&
            !(is_binary && found !~ LONG_ADDRESS)) {
            report(place, "an e-mail address")
        }
    }
    rest = text
    while (match(rest, /\/Users\/[A-Za-z0-9._-]+/)) {
        found = substr(rest, RSTART + 7, RLENGTH - 7)
        rest = substr(rest, RSTART + RLENGTH)
        # The machines of GitHub work in the first folder; every Mac has the second one.
        if (found != "runner" && found != "Shared") {
            report(place, "the home folder of a Mac")
        }
    }
    # Xcode writes the team into the project as soon as somebody signs the app on a Mac. It
    # can add in brackets for which device the team counts.
    if (text ~ /(DEVELOPMENT_TEAM(\[[^]]*\])*"?|DevelopmentTeam) *= *"?[A-Z0-9]/) {
        report(place, "the team of an Apple account")
    }
}

# Reports a file that holds a song or belongs to one. A project of a music program can be
# a folder.
function examine_name(place, name) {
    name = tolower(name)
    # A program computed this recording from the notes of the demo song, so it is no
    # recording of somebody and nobody else has rights in it.
    if (name == "app/demo/shed warm-up.m4a") {
        return
    }
    if (name ~ /\.(aac|ac3|aif|aifc|aiff|amr|au|caf|eac3|flac|m4a|m4b|m4r)"?$/ ||
        name ~ /\.(mka|mp2|mp3|mp4|ogg|opus|snd|w64|wav|wma)"?$/) {
        report(place, "an audio file")
    } else if (name ~ /\.(kar|mid|midi|smf)"?$/) {
        report(place, "a MIDI file")
    } else if (name ~ /\.ad2map"?$/) {
        report(place, "a drum map")
    } else if (name ~ /\.(band|logicx)("?$|\/)/) {
        report(place, "a project of a music program")
    }
}

plain {
    examine("line " NR, $0)
    next
}

# In the output of git, a message is indented and a line of a file starts with a sign. So
# only git itself writes these words at the start of a line.
/^commit / {
    commit = "commit " substr($2, 1, 12)
    in_patch = 0
    next
}

/^diff / {
    in_patch = 1
    in_lines = 0
    next
}

/^@@ / {
    in_lines = 1
    next
}

!in_patch && /^:/ {
    name = $0
    sub(/^.*\t/, "", name)
    examine_name(commit, name)
    examine(commit ", name of a file", name)
    next
}

!in_patch {
    examine(commit ", author or message", $0)
    next
}

in_lines && /^\+/ {
    examine(commit ", " file, substr($0, 2))
    next
}

!in_lines && /^\+\+\+ / {
    file = substr($0, 5)
    sub(/^b\//, "", file)
}

END { exit is_private }
