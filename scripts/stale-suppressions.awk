# Lists every suppression that suppresses nothing.
#
# The first file holds the findings of clang-tidy in a copy of the code without any
# suppression, the second one the suppressions of the code as grep prints them:
#
#   Sources/a.cpp:12:9: error: ... [check-a,check-b]
#   Sources/a.cpp:12:  // NOLINT(check-a): reason
#
# Exits with 1 if it lists anything.

function place(line, parts) {
    match(line, /^[^:]+:[0-9]+:/)
    split(substr(line, 1, RLENGTH), parts, ":")
}

function pattern_of(check) {
    gsub(/[.+]/, "\\\\&", check)
    gsub(/\*/, ".*", check)
    return "^" check "$"
}

# Whether one of the checks has a finding in these lines of the file.
function is_needed(file, first, last, check,    index_of, names, count, name) {
    for (index_of = 1; index_of <= finding_count; ++index_of) {
        if (finding_file[index_of] != file || finding_line[index_of] < first ||
            finding_line[index_of] > last) {
            continue
        }
        count = split(finding_checks[index_of], names, ",")
        for (name = 1; name <= count; ++name) {
            if (names[name] ~ pattern_of(check)) {
                return 1
            }
        }
    }
    return 0
}

# Reports each check of the list that has no finding in these lines.
function examine(file, first, last, list,    checks, count, number) {
    count = split(list, checks, / *, */)
    for (number = 1; number <= count; ++number) {
        if (!is_needed(file, first, last, checks[number])) {
            report(file, first, checks[number] " suppresses nothing")
        }
    }
}

function report(file, line, text) {
    print file ":" line ": " text
    is_stale = 1
}

FNR == NR {
    if (match($0, /\[[^\]]+\]$/)) {
        ++finding_count
        finding_checks[finding_count] = substr($0, RSTART + 1, RLENGTH - 2)
        place($0, parts)
        finding_file[finding_count] = parts[1]
        finding_line[finding_count] = parts[2] + 0
    }
    next
}

{
    place($0, parts)
    file = parts[1]
    line = parts[2] + 0
}

match($0, /diagnostic ignored "-W[^"]+"/) {
    flag = substr($0, RSTART + 22, RLENGTH - 23)
    pragma_line[file] = line
    pragma_check[file] = "clang-diagnostic-" flag
    next
}

/diagnostic pop/ {
    examine(file, pragma_line[file], line, pragma_check[file])
    next
}

/NOLINT/ && !/NOLINT(BEGIN|END|NEXTLINE)?\([^)]+\): [^ ]/ && !/NOLINTEND\([^)]+\)/ {
    report(file, line, "a suppression names its check and its reason")
    next
}

match($0, /NOLINT[A-Z]*\([^)]+\)/) {
    marker = substr($0, RSTART, RLENGTH)
    open = index(marker, "(")
    kind = substr(marker, 1, open - 1)
    list = substr(marker, open + 1, length(marker) - open - 1)
    if (kind == "NOLINTBEGIN") {
        begin_line[file, list] = line
    } else if (kind == "NOLINTEND") {
        examine(file, begin_line[file, list], line, list)
    } else if (kind == "NOLINTNEXTLINE") {
        examine(file, line + 1, line + 1, list)
    } else {
        examine(file, line, line, list)
    }
}

END { exit is_stale }
